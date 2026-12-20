# LM-040 — Categories API (system + custom)

| Field | Value |
|---|---|
| Ticket ID | LM-040 |
| Epic | EPIC 05 — Category Management |
| Priority | P1 |
| Size | S |
| Status | done |
| Recommended agents | backend-engineer |
| Parallel with | LM-030 |

## Objective
List system categories and manage custom ones.

## Background
15 system categories are seeded.

## Scope
- Endpoints per API_CONTRACTS.md

## Out of scope
- Icons

## Dependencies
- LM-010

## Acceptance criteria
- [x] GET returns system + caller's custom categories with nameKm/nameEn
- [x] Custom key unique per user
- [x] Cannot rename system categories

## Technical requirements
- —
- Khmer: nameKm required.

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/categories/**`
- `apps/api/test/categories.test.ts`

## Risks
- —

## Completion evidence
_Completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| GET returns system + caller's custom categories with nameKm/nameEn | `test/categories.test.ts` "lists the 15 system categories…", "includes the caller's custom categories but never another user's"; runtime: 15 system + 1 custom | MET |
| Custom key unique per user | test "custom key is unique per user: duplicate → 409, another user may reuse it"; key always prefixed `c_` so it never collides with a system key (test "a system key can never be taken"); runtime: second POST → `409 CATEGORY_EXISTS` | MET |
| Cannot rename system categories | test "system categories cannot be renamed → 403, unchanged" (DB row checked); runtime: `PATCH /categories/food` → `403 SYSTEM_CATEGORY_READONLY` | MET |
| (brief) Manual transactions accept the caller's custom keys | tests "accepts the caller's own custom key, filters by it, and rejects others'" (`400 UNKNOWN_CATEGORY` for bob), "custom income category on an expense → 400 CATEGORY_MISMATCH"; runtime: expense with `c_coffee` → 201, shown in `/analytics/monthly` with Khmer name | MET |

Files: `apps/api/src/modules/categories/{categories.routes.ts,categories.service.ts}`, `src/lib/openapi.ts` (shared route helpers),
`src/modules/transactions/{manual-transactions.service.ts,transactions.routes.ts}` (category resolved per user), `src/app.ts`, `test/categories.test.ts`,
`test/transactions.test.ts` (unknown key now `UNKNOWN_CATEGORY`; malformed key still `VALIDATION_ERROR`).
No migration (the `categories` table already had `user_id` + unique (`user_id`, `key`)).
Decision: key derived from `nameEn` (`c_<slug>`); no delete endpoint (transactions reference categories); the model only proposes system keys, but edited drafts (`PATCH /assistant/drafts/:id`) and budgets accept custom keys.
Regression proof: removing the user filter from category lookup fails 3 tests.
Checks: `pnpm check` PASS (229 tests at the time). Runtime (`wrangler dev --port 8788`): create 201 → duplicate 409 → rename system 403 → list → transaction with custom key 201.

Coordinator: verified `pnpm check` PASS (273 tests, 19 files) on 2026-12-18 after the backend run; moved to done.
