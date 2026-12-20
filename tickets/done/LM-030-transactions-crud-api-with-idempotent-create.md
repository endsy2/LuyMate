# LM-030 — Transactions CRUD API with idempotent create

| Field | Value |
|---|---|
| Ticket ID | LM-030 |
| Epic | EPIC 04 — Transaction Management |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | backend-engineer, database-engineer |
| Parallel with | LM-021, LM-040 |

## Objective
Manual create, list, edit and soft-delete of transactions.

## Background
Assistant writes exist; manual ones do not.

## Scope
- Endpoints per API_CONTRACTS.md
- `client_id` unique per user for idempotency
- Wallet currency must match

## Out of scope
- Transfers (LM-033)

## Dependencies
- LM-010

## Acceptance criteria
- [x] POST with the same clientId twice creates one row (second returns 200 replay)
- [x] Currency ≠ wallet currency → 409
- [x] amountMinor ≤ 0 → 400
- [x] List paginates by cursor and is user-scoped
- [x] Delete sets deleted_at and excludes from summaries

## Technical requirements
- Migration adds client_id + updated_at

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/transactions/**`
- `apps/api/src/db/schema.ts`
- `apps/api/migrations/*`
- `apps/api/test/transactions.test.ts`

## Risks
- —

## Implementation plan
1. Schema: `transactions.client_id` + `updated_at`, unique (`user_id`, `client_id`), index (`user_id`, `occurred_at`); migration 0003 via `db:generate`.
2. `manual-transactions.service.ts`: create (replay check → validate → INSERT ON CONFLICT DO NOTHING → re-select), keyset list, update (merge + re-validate + conditional write), soft delete.
3. `transactions.routes.ts`: GET/POST `/`, PATCH/DELETE `/{id}` with Zod/OpenAPI; mounted at `/api/v1/transactions`.
4. Confirm replay builds its message from the draft payload (closes KI-12); shared `occurredAtFor`.
5. `test/transactions.test.ts`.

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Same clientId twice → one row, second 200 replay | tests "creates once per clientId…", "concurrent creates with one clientId still save one row" (201 + 200 + 200, 1 row); runtime: create 201, replay 200 | MET |
| Currency ≠ wallet currency → 409 | tests on create and on PATCH; runtime: `409 CURRENCY_MISMATCH` | MET |
| amountMinor ≤ 0 → 400 | test with 0, -500, 1.5, "12000" → `400 Invalid fields: amountMinor`; runtime: amount 0 → 400 | MET |
| Cursor pagination, user-scoped | tests: 5 rows / limit 2 → 3 pages in order, no repeats; same-instant ties walked one by one; bob sees only his own; filters; bad cursor 400 | MET |
| Delete sets deleted_at, excluded from summaries | test checks `deleted_at`, list, daily total and wallet balance; runtime: delete 204 → daily 0, list empty | MET |
| Migration adds client_id + updated_at | `migrations/0003_transactions_client_id.sql` (generated); applied locally with `db:migrate:local` | MET |

Regression proof: removing the currency check fails 2 tests; listing deleted rows fails 1 test.
Checks: `pnpm check` PASS (ai:check, Prettier, lint, typecheck, 172/172 tests).
Runtime (`wrangler dev`): create 201 → replay 200 → mismatch 409 → amount 0 400 → PATCH 15000 (daily 15,000 ៛) → list 1 → DELETE 204 → daily 0, list 0; both paths in `/openapi.json`.
Review (code-reviewer): PASS. Fixed: editing a row in an archived wallet returned 404; concurrent PATCHes could lose an
edit (now `409 EDIT_CONFLICT` via an `updated_at` check — NOT VERIFIED by a test, as true concurrency can't be forced
in the test pool); blank notes stored as `""`; added same-instant pagination and archived-wallet tests.
KI-12 closed: confirm replay message now comes from the confirmed draft (test in `transactions.test.ts`).
