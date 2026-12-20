# AI architecture

Code: `apps/api/src/ai/`. The rest of the API never imports a vendor SDK.

```
route (assistant.routes.ts)            auth, size/type/duration checks
  └─ assistant.service.ts              follow-up? → limits → understand → decide → tool → reply → optional TTS
       ├─ follow-up.service.ts         LM-053: pending clarification (validated fields, 10 min) completed by a bare reply
       ├─ usage.service.ts             daily limits (per user, app-wide), metadata-only tracking (ai_usage)
       ├─ intent.service.ts            provider call + bounded retry → JSON.parse → Zod (modelIntentSchema)
       │                               normalizeTransactions(): amount from user words, currency never guessed,
       │                               Phnom Penh dates, wallet resolved from the user's wallets;
       │                               normalizeTransfer() / normalizeUpdate() reuse the same checks
       ├─ tools/registry.ts            get_summary, get_balance, get_expenses, get_budget_status,
       │                               prepare_transaction, prepare_transfer (drafts of kind transactions/transfer/update/delete)
       ├─ prompts/replies.ts           deterministic km/en reply templates (backend numbers only)
       └─ speech.service.ts            normalizeForSpeech → provider.synthesize → WAV → base64, text fallback
providers/ai-provider.ts               interface + AiProviderError(kind: rate_limited|unavailable|timeout|…)
  ├─ gemini.provider.ts                @google/genai generateContent (JSON schema output; AUDIO modality for TTS)
  └─ mock.provider.ts                  deterministic: dataset fixtures, scripted handlers for tests
```

## Request lifecycle (chat / voice / receipt)
1. JWT verified; `userId` from `sub`. Input validated (text length, audio magic bytes + size + duration, image type + size).
   Compressed audio duration is never taken below `size ÷ format max bitrate` (LM-131), so a large file cannot claim 1 s.
2. `AI_ENABLED` checked. Any pending clarification context is taken (and cleared); if the text is only an amount and/or
   currency, it completes that request without a model call (LM-053). Otherwise daily limits
   (`AI_USER_DAILY_LIMIT`, `AI_APP_DAILY_LIMIT`) and step 3.
3. One structured-output call. Untrusted text is wrapped in `<user_input>` with `<`/`>` neutralised.
4. Output parsed and validated with Zod; invalid → `502 AI_INVALID_OUTPUT`, nothing stored.
5. Decision by backend:
   - `UNKNOWN` or confidence < 0.6 → clarification.
   - `CREATE_EXPENSE`/`CREATE_INCOME` → normalize; any missing/ambiguous field → clarification (missing amount/currency
     only: validated partial items kept for a follow-up); else a **draft** (`assistant_drafts`, 15 min TTL) and a preview.
   - `CREATE_TRANSFER` → amount from the user's words, both wallets resolved among the user's same-currency wallets
     (other currency → `CURRENCY_MISMATCH`, no conversion) → draft kind `transfer` (LM-033).
   - `DELETE_TRANSACTION` / `UPDATE_TRANSACTION` → target = the user's latest transaction → draft kind `delete`/`update`
     with a before/after preview; confirm applies only if the row is unchanged since the preview (LM-054).
   - Read intents (incl. `GET_BUDGET_STATUS`, LM-091) → registered tool with Zod params; totals per currency from SQL.
6. Reply text from templates. If `voiceReply`, TTS (with its own limits); failure → `audio: null` + `audioError`.
7. `POST /assistant/confirm` applies the draft idempotently (deterministic ids / guarded updates in one D1 batch).
   `PATCH /assistant/drafts/:id` lets the user correct items first (LM-051). The model is never involved in the write.

## Safety properties (tested)
- Model output cannot write data, choose a user, run SQL or produce displayed numbers.
- Mutations always need explicit confirmation; confirm is idempotent and user-scoped (foreign draft → 404).
- No prompts, transcripts, audio or amounts are logged. The clarification context stores validated fields only
  (decimal amount, currency, category, day), never words or transcripts.
- Audio is processed in memory only. Receipt images are stored in R2 only when the user sends `store=true` (explicit consent),
  with `RECEIPT_RETENTION_DAYS` retention (daily cron purge), owner-only download, and removal on account deletion (LM-111).

## Endpoint status
| Endpoint | Status |
|---|---|
| `POST /api/v1/assistant/chat` | Implemented, mock-verified, runtime-checked with `wrangler dev` |
| `POST /api/v1/assistant/voice` | Implemented, mock-verified (real Khmer audio accuracy NOT VERIFIED, LM-052/LM-062) |
| `POST /api/v1/assistant/tts` | Implemented, mock-verified (real Gemini TTS output NOT VERIFIED) |
| `POST /api/v1/assistant/confirm` | Implemented, verified (tests + runtime) |
| `POST /api/v1/assistant/receipt` | Implemented; image stored only with `store=true` consent (LM-111); mock-verified |
| `PATCH /api/v1/assistant/drafts/:id` | Implemented (LM-051), verified (tests + runtime) |
