# LM-080 — Daily spending summary API

| Field | Value |
|---|---|
| Ticket ID | LM-080 |
| Epic | EPIC 09 — Dashboard and Analytics |
| Priority | P0 |
| Size | S |
| Status | done |
| Recommended agents | backend-engineer |
| Parallel with | LM-004, LM-010, LM-070 |

## Objective
`GET /api/v1/analytics/daily` returns today's (or a date's) totals per currency.

## Background
Vertical slice step 7.

## Scope
- New `analytics` module reusing `summarizePeriod`
- Validates date; defaults to Phnom Penh today

## Out of scope
- Monthly/compare (LM-082/083)

## Dependencies
- None

## Acceptance criteria
- [x] After confirming en-001, daily returns expense {USD: 200, KHR: 8000}
- [x] Another user's data never included
- [x] Invalid date → 400
- [x] Date boundary uses Asia/Phnom_Penh (test at 23:30 local)

## Technical requirements
- Per-currency totals only

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/analytics/**`
- `apps/api/src/app.ts`
- `apps/api/test/analytics.test.ts`
- `docs/api/API_CONTRACTS.md`

## Risks
- —

## Implementation plan
1. `modules/analytics/analytics.routes.ts`: `GET /daily` (createRoute, requireAuth), optional `date` validated with `isIsoDate`.
2. Default date = `localDate(now)` (Phnom Penh); totals from `summarizePeriod(date, date)`; mount at `/api/v1/analytics`.
3. `test/analytics.test.ts`; `makeClient` gains an optional clock for the 23:30 / 00:30 boundary test.

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| After confirming en-001 → expense {USD: 200, KHR: 8000} | test "after confirming en-001…"; runtime: chat → confirm 200 → daily `{"USD":200,"KHR":8000}`, count 2 | MET |
| Another user's data never included | test "never includes another user's transactions"; runtime: second user's daily all zero | MET |
| Invalid date → 400 | test with `2026-02-30`, `18-12-2026`, `today`, a datetime (input not echoed); runtime: 400 `Invalid fields: date` | MET |
| Phnom Penh day boundary (23:30 local) | test: saved at 23:30 local counts for Dec 18; at 00:30 local (17:30 UTC, still Dec 18 in UTC) default date is Dec 19 and empty | MET |
| Per-currency totals only | response has separate `USD` and `KHR` fields from `sumByCurrency` | MET |

Regression proof: replacing the Phnom Penh date with a UTC date makes the boundary test fail.
Also: 401 without a token (test + runtime); path listed in `/openapi.json` (runtime).
Checks: `pnpm check` PASS (ai:check, Prettier, lint, typecheck, 142/142 tests).
Review: none assigned beyond the implementer (size S, backend-engineer only); read-only, user-scoped endpoint.
