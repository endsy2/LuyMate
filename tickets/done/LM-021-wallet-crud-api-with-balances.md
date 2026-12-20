# LM-021 — Wallet CRUD API with balances

| Field | Value |
|---|---|
| Ticket ID | LM-021 |
| Epic | EPIC 03 — Wallet Management |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | backend-engineer, database-engineer |
| Parallel with | LM-012, LM-030 |

## Objective
Users can list, create, rename and archive wallets and see balances.

## Background
Only repository helpers exist.

## Scope
- Endpoints per API_CONTRACTS.md
- Currency immutable after creation

## Out of scope
- Transfers (LM-033)

## Dependencies
- LM-010

## Acceptance criteria
- [x] GET returns balances computed from transactions (minor units) per wallet
- [x] Creating a wallet with currency other than USD/KHR → 400
- [x] Another user's wallet → 404
- [x] Archived wallets excluded from assistant wallet resolution

## Technical requirements
- Use `walletBalances`

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/wallets/**`
- `apps/api/test/wallets.test.ts`

## Risks
- —

## Completion evidence
_Completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| GET returns balances computed from transactions (minor units) per wallet | `test/wallets.test.ts` "balances = opening + income − expense in minor units, deleted rows excluded" (138,000 ៛ / $97.50); runtime: −7,000 after a 7,000 ៛ expense | MET |
| Creating a wallet with currency other than USD/KHR → 400 | test "currency other than USD/KHR → 400…" (EUR, THB, fractional, negative); runtime: EUR → 400 | MET |
| Another user's wallet → 404 | test "another user's wallet → 404 and unchanged" (PATCH and DELETE) | MET |
| Archived wallets excluded from assistant wallet resolution | test "archived wallets are excluded: archiving the only KHR wallet asks which wallet" (`MISSING_WALLET`) | MET |
| (brief) Currency immutable; archive instead of delete when it has transactions | tests "renames and archives; currency is immutable" (PATCH `currency` → 400), "deletes an unused wallet but archives one with transactions"; runtime: same | MET |

Endpoints: `GET/POST /api/v1/wallets`, `PATCH/DELETE /api/v1/wallets/:id`. Files: `apps/api/src/modules/wallets/{wallets.routes.ts,wallets.service.ts,wallets.repository.ts}`
(`walletBalances` gained `includeArchived`/`walletId` options and an `archived` flag), `src/app.ts`, `test/wallets.test.ts`. No migration.
Decision: GET lists archived wallets too (flagged), so the app can restore them; DELETE returns `{deleted, archived}` (200) rather than 204.
Regression proof: flipping the expense sign in the balance SQL fails the balance test.
Checks: `pnpm check` PASS. Runtime (`wrangler dev --port 8788`): list → EUR 400 → create USD 201 → PATCH currency 400 → DELETE used wallet → archived → DELETE unused → deleted.

Coordinator: verified `pnpm check` PASS (273 tests, 19 files) on 2026-12-18 after the backend run; moved to done.
