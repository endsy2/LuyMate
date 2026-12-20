# System design

## Components
| Component | Tech | Responsibility |
|---|---|---|
| Mobile app | Flutter | UI, recording, playback, local cache (later), secure token storage |
| API | Hono on Cloudflare Workers | Auth, validation, business logic, AI orchestration |
| Database | Cloudflare D1 (SQLite) via Drizzle | Users, wallets, categories, transactions, drafts, AI usage |
| Object storage | Cloudflare R2 (`RECEIPTS`) | Reserved for consented receipt storage (unused) |
| AI | Gemini via `@google/genai` | Understanding (`gemini-3.5-flash-lite`), speech (`gemini-3.8-flash-lite-tts`) |

## Vertical slice sequence (Milestone 1)
```
User        Flutter app                 API (Worker)                         Gemini            D1
 │ speak ──► record WAV/AAC ≤60s
 │           POST /assistant/voice ───► auth, magic bytes, size, duration
 │                                      limits (ai_usage) ───────────────────────────────────► count
 │                                      understand(audio) ──────────────► JSON (intent, items, transcript)
 │                                      Zod validate, parse amountText, resolve wallet ───────► wallets
 │                                      create draft ────────────────────────────────────────► assistant_drafts
 │ ◄── preview card (Khmer) ◄────────── 200 {status: preview, draft, message, transcript}
 │ tap ✓ ──► POST /assistant/confirm ─► idempotent batch insert ───────────────────────────► transactions
 │           (LM-070: response includes confirmation text + optional audio)
 │           GET /analytics/daily (LM-080) ► per-currency totals ─────────────────────────► SUM by local_date
 │ ◄── updated "today" card + spoken Khmer confirmation (WAV via just_audio)
```

## Cross-cutting concerns
- **Auth**: HS256 JWT (`sub`, `exp` required). Prototype tokens via device registration (LM-010). Production auth
  provider is a later decision (LM-014).
- **Authorization**: every repository query filters by `userId`; foreign resources return 404.
- **Validation**: Zod for every request body and every model output; magic-byte checks for uploads.
- **Errors**: `{ error: { code, message } }` with stable codes (see API contracts).
- **Observability**: Workers observability enabled; structured JSON logs without personal data.
- **Configuration**: validated at first request per isolate; invalid config → 500 `CONFIG_INVALID` (keys only, no values).
- **Idempotency**: assistant writes through drafts + deterministic ids; manual creates will use client-generated
  ids (LM-030, LM-121).
- **Time**: UTC ms + `local_date` (Asia/Phnom_Penh).

## Security
- Secrets only in `.dev.vars` (git-ignored) or Wrangler secrets. `.dev.vars.example` has placeholders.
- `secureHeaders()` on all responses; CORS is not enabled (native app) until a web client exists (LM-131).
- Prompt injection: untrusted content delimited and neutralised; model output cannot trigger writes or reads
  beyond registered, user-scoped tools.
- Privacy: audio and receipt images processed in memory; not persisted; AI usage table stores metadata only.
- Limits: per-user/app daily AI limits, input size/duration caps; a per-minute burst limit per user or IP (LM-131).

## Scaling notes (prototype ceilings)
- Daily limit counting in D1 is approximate under concurrency (KI-03).
- D1 single-region; acceptable for prototype latency in Cambodia (verify in pilot).
