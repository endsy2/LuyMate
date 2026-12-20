# LM-070 — Spoken Khmer confirmation after saving

| Field | Value |
|---|---|
| Ticket ID | LM-070 |
| Epic | EPIC 08 — Khmer Text-to-Speech |
| Priority | P0 |
| Size | S |
| Status | done |
| Recommended agents | backend-engineer, ai-engineer |
| Parallel with | LM-004, LM-010, LM-080 |

## Objective
`POST /assistant/confirm` can return a confirmation message and optional audio.

## Background
Vertical slice step 8.

## Scope
- Optional `locale`, `voiceReply` in confirm body
- Message from `confirmedText()` + amounts
- TTS via `synthesizeSpeech` with text fallback; replay does not call TTS twice unnecessarily

## Out of scope
- Playback (LM-071)

## Dependencies
- None

## Acceptance criteria
- [x] Confirm with voiceReply=true returns `message.text` (e.g. បានរក្សាទុក ១ ប្រតិបត្តិការ…) and WAV audio (mock)
- [x] TTS failure still returns 200 with audioError
- [x] voiceReply=false never calls TTS (test)
- [x] Idempotency behaviour unchanged

## Technical requirements
- Update API_CONTRACTS.md
- Khmer: Reply/message text has km and en variants; Khmer amounts use Khmer digits.

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/assistant/assistant.routes.ts`
- `apps/api/src/ai/prompts/replies.ts`
- `apps/api/test/assistant.test.ts`

## Risks
- —

## Implementation plan
1. `confirmDraft` also returns per-currency `totals` (expense/income) from the saved items; the replay path reads them from the saved rows.
2. `replies.ts` `savedText(count, totals, locale)`: `confirmedText` + per-currency expense/income, Khmer digits for `km`.
3. Confirm route: body gains `locale` and `voiceReply`; always returns `message`; calls `synthesizeSpeech` only when `voiceReply` is true, with text fallback.
4. Tests in `test/assistant.test.ts` → "spoken confirmation (LM-070)".

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| voiceReply=true → `message.text` + WAV audio (mock) | test "voiceReply=true returns Khmer text…": `បានរក្សាទុក ២ ប្រតិបត្តិការ។ ចំណាយ ៨,០០០ ៛ និង $២.០០។`, RIFF header, 100 ms; runtime on `wrangler dev`: `បានរក្សាទុក ១ ប្រតិបត្តិការ។ ចំណាយ ១២,០០០ ៛។` + `audio/wav` | MET |
| TTS failure → 200 with audioError | test "TTS failure still returns 200…" (`TTS_UNAVAILABLE`, 2 rows saved); test "TTS disabled…" (`TTS_DISABLED`) | MET |
| voiceReply=false never calls TTS | test "voiceReply=false (and the default) never calls TTS" (`calls.synthesize` = 0); runtime replay without voice → `audio: null` | MET |
| Idempotency unchanged | existing confirmation tests pass; test "a replayed confirm keeps the same ids and message…" | MET |
| km and en text; Khmer digits | tests for km, en and income lines (`savedText`) | MET |

Regression proof: forcing TTS on for every confirm makes 2 tests fail.
Checks: `pnpm check` PASS (ai:check, Prettier, lint, typecheck, 151/151 tests).
Review (code-reviewer): PASS. Fixed: a database error in TTS bookkeeping after the save could return 500 — the confirm
handler now falls back to `audioError: TTS_UNAVAILABLE` (NOT VERIFIED by a test: no simple way to make D1 fail in the
test pool). Added the suggested tests (replay with voice synthesizes again; TTS disabled). Logged as KI-12: the replay
query ignores `deleted_at`, relevant once edit/delete exists (LM-030).
