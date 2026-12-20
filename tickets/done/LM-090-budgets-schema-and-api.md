# LM-090 — Budgets schema and API

| Field | Value |
|---|---|
| Ticket ID | LM-090 |
| Epic | EPIC 10 — Budget Management |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | database-engineer, backend-engineer |
| Parallel with | — |

## Objective
Monthly budgets per category and currency with spent/remaining.

## Background
—

## Scope
- `budgets` table
- Endpoints per API_CONTRACTS.md

## Out of scope
- Alerts

## Dependencies
- LM-030
- LM-040

## Acceptance criteria
- [x] Unique per user/category/currency/month
- [x] Status computed from transactions in minor units
- [x] Cross-user → 404

## Technical requirements
- Migration

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/budgets/**`
- `apps/api/src/db/schema.ts`
- `apps/api/migrations/*`

## Risks
- —

## Completion evidence
_Completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| Unique per user/category/currency/month | unique index `budgets_user_cat_cur_month_idx` (migration 0005); test "unique per user/category/currency/month: PUT again replaces the limit" (same id, 4 rows for 4 distinct keys) | MET |
| Status computed from transactions in minor units | test "status is computed from transactions in minor units, per currency and month" (other month, category, currency and deleted rows excluded → spent 45,000, remaining 55,000), "over budget → negative remaining"; runtime: spent 45,000 / remaining 55,000 | MET |
| Cross-user → 404 | test "cross-user → 404 and invisible" | MET |

Endpoints: `GET /api/v1/budgets?month=`, `PUT /api/v1/budgets`, `DELETE /api/v1/budgets/:id`. Migration: `apps/api/migrations/0005_budgets.sql`.
Files: `src/modules/budgets/{budgets.routes.ts,budgets.service.ts}`, `src/db/schema.ts`, `src/app.ts`, `test/budgets.test.ts`, `test/helpers.ts`.
Decisions: expense categories only (system or custom); `PUT` answers 200 for both create and replace; ordering is creation time, then category key, then currency.
Regression proof: dropping the currency condition from the spent join fails the status test.
Checks: `pnpm check` PASS (256 tests). Runtime (`wrangler dev --port 8788`): PUT 200 → expense → GET spent 45,000 → income category 400.

Coordinator: verified `pnpm check` PASS (273 tests, 19 files) on 2026-12-18 after the backend run; moved to done.
