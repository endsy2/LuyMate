# LM-020 — Default wallets on registration

| Field | Value |
|---|---|
| Ticket ID | LM-020 |
| Epic | EPIC 03 — Wallet Management |
| Priority | P0 |
| Size | S |
| Status | done |
| Recommended agents | backend-engineer |
| Parallel with | — |

## Objective
Every new user has `Cash KHR` and `Cash USD` wallets so the assistant can resolve a wallet without setup.

## Background
Wallet resolution needs exactly one wallet per currency (MISSING_WALLET otherwise).

## Scope
- Create two wallets in the register transaction (D1 batch)
- Khmer default names (សាច់ប្រាក់ រៀល / សាច់ប្រាក់ ដុល្លារ)

## Out of scope
- Wallet CRUD (LM-021)

## Dependencies
- LM-010

## Acceptance criteria
- [x] Registering creates exactly one KHR and one USD wallet with opening balance 0
- [x] Re-registering the same device does not duplicate wallets
- [x] A voice/chat expense right after registration returns `preview` (integration test)

## Technical requirements
- Atomic with user creation
- Khmer: Wallet names localized by the user's locale at registration.

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/auth/**`
- `apps/api/src/modules/wallets/**`
- `apps/api/test/auth.test.ts`

## Risks
- —

## Implementation plan
1. `wallets.repository.ts`: `defaultWalletRows(userId, locale, now)` returns one KHR and one USD cash wallet, opening 0, name by locale.
2. `auth.repository.ts` `createUserWithDevice`: insert those rows in the same `db.batch` as the user and device (atomic).
3. Tests in `test/auth.test.ts`: Khmer names, English names, no duplicates on re-register, Khmer expense → preview.

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| One KHR + one USD wallet, opening 0 | test "registering creates one KHR and one USD cash wallet at 0, named in Khmer"; runtime: `wrangler d1 execute` showed both rows at 0 | MET |
| Re-register does not duplicate | test "re-registering the same device does not duplicate wallets" (2 rows); runtime: re-register 200 | MET |
| Expense right after registration → `preview` | test "a Khmer expense right after registration returns a preview on the new KHR wallet" (wallet belongs to the new user); runtime: `ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ` → preview 12000 KHR | MET |
| Atomic with user creation | wallets are a third statement in the existing `db.batch` (one D1 transaction) | MET |
| Names localized by locale | tests for `km` and `en` | MET |

Regression proof: with the wallet insert removed, the 4 new tests fail (16 others pass).
Checks: `pnpm check` PASS (ai:check, Prettier, lint, typecheck, 137/137 tests).
Review: none assigned beyond the implementer (size S, backend-engineer only); not a security-sensitive change.
