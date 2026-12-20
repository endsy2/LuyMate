# LM-053 — Clarification follow-up turns

| Field | Value |
|---|---|
| Ticket ID | LM-053 |
| Epic | EPIC 06 — AI Assistant and Intent Recognition |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | ai-engineer, backend-engineer |
| Parallel with | — |

## Objective
Answering 'riel or dollars?' completes the pending request without repeating it.

## Background
KI-08.

## Scope
- Store pending clarification context (validated items + missing fields) server-side, 10 min TTL
- Next message resolves missing fields

## Out of scope
- Multi-turn small talk

## Dependencies
- LM-050

## Acceptance criteria
- [x] 'ថ្ងៃនេះចាយ ៥០០០ ទិញនំ' then 'រៀល' produces a 5000 KHR preview (test)
- [x] Context is user-scoped and expires
- [x] No raw conversation stored

## Technical requirements
- No prompt/transcript persistence beyond validated fields
- Khmer: Reply/message text has km and en variants; Khmer amounts use Khmer digits.

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/ai/**`
- `apps/api/src/db/schema.ts`

## Risks
- —

## Completion evidence
_API part completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| 'ថ្ងៃនេះចាយ ៥០០០ ទិញនំ' then 'រៀល' produces a 5000 KHR preview (test) | `test/follow-up.test.ts` first test (also asserts the reply makes no model call and the context is consumed); runtime: clarification `MISSING_CURRENCY` → `រៀល` → preview ៥,០០០ ៛ | MET |
| Context is user-scoped and expires | tests "another user never uses the context", "an expired context is never used" (10 min + 1 ms) | MET |
| No raw conversation stored | test "stores only validated fields, never the words" (payload = `{intent, items:[{type, amount:"5000", currency, categoryKey, dayOffset, isoDate}]}`, no Khmer text) | MET |

Also tested: English `dollars` follow-up, `MISSING_AMOUNT` + `១ម៉ឺនរៀល`, a new full request replaces the context, ambiguous amounts are not kept, `isBareMoneyAnswer` cases.
Migration: `apps/api/migrations/0004_assistant_contexts.sql` (table `assistant_contexts`, one row per user, `expires_at`). Applied locally with `db:migrate:local`.
Files: `src/ai/services/follow-up.service.ts`, `src/ai/services/assistant.service.ts` (model call moved into `callModel`; follow-up resolved first),
`src/lib/khmer-number.ts` (`isBareMoneyAnswer`), `src/ai/services/intent.service.ts` (export `normalizedText`), `src/db/schema.ts`, `test/follow-up.test.ts`, `test/helpers.ts`.
Decisions: only `MISSING_AMOUNT`/`MISSING_CURRENCY` are resumable; the reply is handled deterministically (no model call, no AI usage row) and re-run through the
same `normalizeTransactions` as a first request; every new assistant request clears the context; voice replies are not used for follow-up (text only).
The mock provider needed no new fixture (the reply never reaches the model).
Regression proof: ignoring `expires_at` fails "an expired context is never used".
Checks: `pnpm check` PASS (229 tests). Runtime (`wrangler dev --port 8788`): see first row.

## Completion evidence — mobile (coordinator)
No app change needed: the follow-up reply is an ordinary chat message; clarification text renders (test "clarification and answers render their text"). Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
