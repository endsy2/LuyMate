# LM-131 — Burst rate limiting, duration verification and CORS policy

| Field | Value |
|---|---|
| Ticket ID | LM-131 |
| Epic | EPIC 14 — Security and Privacy |
| Priority | P1 |
| Size | S |
| Status | done |
| Recommended agents | backend-engineer, security-reviewer |
| Parallel with | — |

## Objective
Per-minute limits on all routes and stronger audio duration checks.

## Background
KI-03, KI-07.

## Scope
- Per-user/IP per-minute limit (D1 or Durable Object; no Redis)
- Duration estimate for compressed audio from size/bitrate
- Explicit CORS config (closed by default)

## Out of scope
- WAF

## Dependencies
- None

## Acceptance criteria
- [x] 61st request in a minute → 429 (test)
- [x] Audio claiming 1 s but 4 MB AAC → rejected (test)
- [x] No CORS headers unless configured

## Technical requirements
- Free tier only

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/lib/**`
- `apps/api/src/app.ts`

## Risks
- —

## Completion evidence
_Completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| 61st request in a minute → 429 (test) | `test/security.test.ts` "61st request in a minute → 429 RATE_LIMITED; other users unaffected; next minute resets" and per-IP test for unauthenticated calls; runtime: 61 calls → 60×200, 1×429 | MET |
| Audio claiming 1 s but 4 MB AAC → rejected (test) | test "a 3.9 MB AAC claiming 1 s is rejected as too long" (413 `AUDIO_TOO_LONG`), honest 80 KB/10 s accepted; runtime: 3.9 MB AAC → 413 | MET |
| No CORS headers unless configured | tests "no CORS headers unless configured", "allow-listed origins only, when CORS_ALLOWED_ORIGINS is set"; runtime: no `access-control-*` headers by default | MET |

Design: D1 table `rate_limits` (migration `apps/api/migrations/0009_rate_limits.sql`), one atomic upsert per `/api/v1/*` request, fixed one-minute windows,
key = user (valid access token) or HMAC of the IP bucket; `Retry-After` header; old windows purged by the daily cron. No Redis / Durable Object.
Config: `RATE_LIMIT_PER_MINUTE` (60), `CORS_ALLOWED_ORIGINS` (empty = closed) in `src/env.ts` + `wrangler.jsonc`; tests set the limit to 100000 except in `test/security.test.ts`.
Audio: `minDurationMs()` in `src/lib/audio.ts` (size ÷ format ceiling: 320 kbps compressed, 1,536 kbps WAV/FLAC); the voice route uses `max(claimed, estimate)`.
Files: `src/lib/rate-limit.ts`, `src/lib/crypto.ts` (`ipBucket` moved here, re-exported from auth.service), `src/lib/audio.ts`, `src/app.ts`, `src/scheduled.ts`, `src/db/schema.ts`,
`src/modules/assistant/assistant.routes.ts`, `vitest.config.ts`, `test/security.test.ts`, `test/helpers.ts`.
Known limit (ponytail note in code): a fixed window allows up to 2× the limit across a minute boundary; each request costs one D1 write.
Regression proof: allowing one extra request fails both limiter tests; ignoring the size estimate fails the AAC test.
Checks: `pnpm check` PASS (272 tests). Runtime (`wrangler dev --port 8788`): see rows above.

Coordinator: verified `pnpm check` PASS (273 tests, 19 files) on 2026-12-18 after the backend run; moved to done.
