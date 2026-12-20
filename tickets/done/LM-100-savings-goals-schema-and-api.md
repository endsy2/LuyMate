# LM-100 — Savings goals schema and API

| Field | Value |
|---|---|
| Ticket ID | LM-100 |
| Epic | EPIC 11 — Savings Goals |
| Priority | P2 |
| Size | M |
| Status | done |
| Recommended agents | database-engineer, backend-engineer |
| Parallel with | — |

## Objective
Goals with target, progress and contributions.

## Background
—

## Scope
- `savings_goals` table + endpoints

## Out of scope
- Interest

## Dependencies
- LM-021

## Acceptance criteria
- [x] Contribution currency must match goal currency
- [x] Progress in minor units

## Technical requirements
- Migration

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/savings/**`

## Risks
- —

## Completion evidence
_Completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| Contribution currency must match goal currency | `test/savings.test.ts` "contribution currency must match the goal currency → 409"; runtime: KHR wallet into USD goal → 409 | MET |
| Progress in minor units | test "creates a goal and tracks progress in minor units; contributions are idempotent" (saved 2,500 → 2,501; remaining); runtime saved 2,500 / remaining 97,500 | MET |

Also: another user's goal or wallet → 404; validation; idempotent `clientId`; a wallet with contributions is archived, not deleted.
Endpoints: `GET/POST /api/v1/savings-goals`, `POST /api/v1/savings-goals/:id/contributions`. Migration: `apps/api/migrations/0007_savings_goals.sql`
(`savings_goals`, `savings_contributions`). Files: `src/modules/savings/{savings.routes.ts,savings.service.ts}`, `src/modules/wallets/wallets.service.ts`, `src/db/schema.ts`, `test/savings.test.ts`.
Decision for the coordinator: a contribution is an allocation record and does NOT move money out of the wallet balance (no transaction row). Progress is
summed from contributions, never stored (the planned `saved_minor` column was not added). No goal edit/delete endpoint yet.
Regression proof: removing the goal-currency check fails the 409 test.
Checks: `pnpm check` PASS. Runtime (`wrangler dev --port 8788`): create 201 → contribute 201 → replay 200 → KHR wallet 409 → list.

Coordinator: verified `pnpm check` PASS (273 tests, 19 files) on 2026-12-18 after the backend run; moved to done.
