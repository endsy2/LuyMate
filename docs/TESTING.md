# Testing

## Layers
| Layer | Where | Runs in | Command |
|---|---|---|---|
| Pure unit (money, Khmer parser, dates, audio, config) | `apps/api/test/lib.test.ts` | workerd | `pnpm --filter @luymate/api test` |
| API integration (routes + local D1 + mock AI) | `apps/api/test/*.test.ts` | workerd + Miniflare D1 | same |
| AI contract (dataset through parser/normalizer) | `apps/api/src/ai/evaluation/evaluation.test.ts` | workerd | same |
| Real model evaluation (opt-in, paid) | `apps/api/src/ai/evaluation/gemini.eval.test.ts` | Node | `RUN_GEMINI_EVAL=1 GEMINI_API_KEY=… pnpm --filter @luymate/api eval:gemini` |
| Flutter unit + widget | `apps/mobile/test/` | Dart VM | `cd apps/mobile && flutter test` |
| End to end (vertical slice) | `apps/mobile/integration_test/` + `apps/api/test/vertical-slice.test.ts` | Android emulator + workerd | `scripts/e2e.sh` |

`pnpm check` = `ai:check` + Prettier + ESLint + `tsc --noEmit` + Vitest.

## Rules
- No network and no real Gemini calls in `pnpm test` or CI. Use `MockProvider` (default fixture behaviour, or
  per-test `understand`/`synthesize` handlers to simulate invalid output, outages, rate limits).
- D1 storage is shared within a test file: call `resetData()` in `beforeEach`, then `seedUser()`.
- Time is fixed in tests (`NOW` = 2026-12-18 10:00 Phnom Penh) via `createApp({ now })`.
- Every money/parsing/auth/limit change needs a test that would fail without it.
- Authorization tests: every user-scoped endpoint gets a cross-user test expecting 404.
- Khmer: use real Khmer strings and Khmer digits in tests and fixtures; data is fictional.

## Covered scenarios (API assistant; other modules have their own file in `apps/api/test/`)
Khmer/English/mixed extraction, Khmer numerals and number words, multiple transactions, mixed currencies, relative
dates, ambiguous amount, missing currency (including a hallucinated model currency), contradictory model amount,
invalid model output (bad JSON, unknown intent, extra fields), confirm + duplicate confirm (idempotent), expired
draft, cross-user draft/summary isolation, per-user and app-wide daily limits, provider outage with bounded
retries, provider rate limit, AI disabled, TTS success/disabled/unavailable fallback, no TTS on text-only requests,
malformed audio, over-long WAV, delimiter-escape prompt injection, injected instructions in text and receipts,
config validation without leaking secrets, DB CHECK constraint, category seed sync, OpenAPI document, 10-item draft
confirm, per-item currency evidence, `amountText` provenance, category/type mismatch, archived wallet at confirm,
space thousands separators, cents-only amounts, TTS with out-of-range numbers.

## End-to-end (vertical slice)

`scripts/e2e.sh` runs the API slice test, then the Flutter `integration_test` on a running Android emulator against an
isolated local API with the mock AI. Start an emulator first (`flutter emulators --launch luymate_pixel`), or use
`SKIP_DEVICE=1` for the API part only.
