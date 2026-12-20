# AI cost management

## Controls (implemented)
| Control | Where | Behaviour |
|---|---|---|
| Master AI switch | `AI_ENABLED` | Off → 503 `AI_DISABLED`; no provider call |
| Mock by default | `AI_PROVIDER=mock` in `wrangler.jsonc` | Local dev and tests are free |
| TTS switch | `TTS_ENABLED` | Off → text only |
| TTS only on request | `voiceReply` flag | Text-only requests never call TTS |
| Per-user daily limits | `AI_USER_DAILY_LIMIT`, `TTS_USER_DAILY_LIMIT` | 429 `AI_USER_LIMIT_REACHED`; TTS → `TTS_LIMIT_REACHED` (text still returned) |
| App-wide daily limits | `AI_APP_DAILY_LIMIT`, `TTS_APP_DAILY_LIMIT` | 429 `AI_QUOTA_EXHAUSTED` with "enter it manually" message |
| Input caps | text chars, audio bytes/seconds, image bytes | 413 before any AI call |
| Output cap | `AI_MAX_OUTPUT_TOKENS` | Bounded structured output |
| Timeout | `AI_TIMEOUT_MS` | SDK request timeout |
| Bounded retries | `AI_MAX_RETRIES` | Only transient errors; rate limit → 503 `AI_RATE_LIMITED` |
| Cheap models | Flash-Lite for both | No silent fallback to other models |
| Deterministic replies | templates | No second model call to phrase answers |

## Usage tracking
Table `ai_usage` (one row per provider call, success or failure): user id, kind (`llm`/`tts`), request type, model,
input/output tokens, audio ms, latency, success, error code, estimated cost (micro-USD), Phnom Penh date.
No prompts, transcripts, audio, images, replies or amounts. A JSON log line with the same fields (without user id)
is printed for Workers observability.

## Pricing
`apps/api/src/ai/config/pricing.ts` is the only place prices live. Values are `null` until checked on Google's
official pricing page (record `verifiedOn`); with `null`, cost is stored as NULL rather than guessed.

## Known ceiling
Limits are count-then-call in D1, so bursts can overshoot slightly (KNOWN_ISSUES KI-03).
