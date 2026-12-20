# LM-012 — User profile API (GET/PATCH /users/me)

| Field | Value |
|---|---|
| Ticket ID | LM-012 |
| Epic | EPIC 02 — Authentication and User Profile |
| Priority | P1 |
| Size | S |
| Status | done |
| Recommended agents | backend-engineer |
| Parallel with | LM-021 |

## Objective
Users can read and update display name and language.

## Background
Profile language drives replies and UI.

## Scope
- Endpoints per API_CONTRACTS.md

## Out of scope
- Avatars

## Dependencies
- LM-010

## Acceptance criteria
- [x] GET returns the caller's profile only
- [x] PATCH validates locale ∈ {km,en} and displayName ≤ 50 chars
- [x] 401 without token

## Technical requirements
- User-scoped queries

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/users/**`
- `apps/api/test/users.test.ts`

## Risks
- —

## Completion evidence
_Completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| GET returns the caller's profile only | `test/users.test.ts` "returns only the caller's profile"; identity from JWT `sub` only | MET |
| PATCH validates locale ∈ {km,en} and displayName ≤ 50 chars | tests "locale ∉ {km,en}, displayName > 50 chars, empty body, unknown field → 400" (50 Khmer chars accepted), "updates displayName (Khmer) and locale of the caller only"; runtime: `fr` → 400 | MET |
| 401 without token | test "401 without token" (GET and PATCH); runtime 401 | MET |

Endpoints: `GET/PATCH /api/v1/users/me`. Files: `apps/api/src/modules/users/{users.routes.ts,users.service.ts}`, `src/app.ts`, `test/users.test.ts`. No migration.
Regression proof: raising the 50-char limit to 500 fails the validation test.
Checks: `pnpm check` PASS. Runtime (`wrangler dev --port 8788`): GET 200 → PATCH Khmer name + en 200 → locale fr 400 → no token 401.

Coordinator: verified `pnpm check` PASS (273 tests, 19 files) on 2026-12-18 after the backend run; moved to done.
