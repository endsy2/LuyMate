# LM-132 — Data export and account deletion

| Field | Value |
|---|---|
| Ticket ID | LM-132 |
| Epic | EPIC 14 — Security and Privacy |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | backend-engineer, security-reviewer |
| Parallel with | — |

## Objective
Users can export and permanently delete their data.

## Background
Privacy requirement.

## Scope
- Endpoints per API_CONTRACTS.md

## Out of scope
- —

## Dependencies
- LM-010

## Acceptance criteria
- [x] Export contains only the caller's rows
- [x] Delete removes all user rows (and R2 objects when LM-111 exists); token revoked
- [x] Deletion is batched and idempotent

## Technical requirements
- Irreversible: require confirmation parameter

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/users/**`

## Risks
- —

## Completion evidence
_Completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| Export contains only the caller's rows | `test/privacy.test.ts` "contains only the caller's rows and no hashes or secrets" (two fully populated users; no bob ids, no hashes, refresh token or R2 keys); runtime: export 200 with per-table counts | MET |
| Delete removes all user rows (and R2 objects when LM-111 exists); token revoked | test "removes every user row and R2 object, revokes tokens, keeps other users, is repeatable" (13 tables at 0 for the user, bob unchanged, R2 object gone, refresh → 401, old access token → 401); runtime: DELETE 202 → GET /users/me 401 → refresh 401 | MET |
| Deletion is batched and idempotent | all rows deleted in one D1 batch (atomic); R2 first; repeat call → 202 (test + runtime) | MET |
| (technical) Irreversible: require confirmation parameter | `?confirm=DELETE` required; test "requires confirm=DELETE" (missing/other → 400, nothing deleted); runtime 400 | MET |

Endpoints: `GET /api/v1/users/me/export`, `DELETE /api/v1/users/me?confirm=DELETE`. Files: `src/modules/users/{users.routes.ts,users.service.ts}`,
`src/lib/auth.ts` (`requireToken` = JWT only; `requireAuth` = JWT + account exists, used by every other route), `src/app.ts`, `test/privacy.test.ts`. No migration.
Decisions for the coordinator: confirmation is a query parameter (DELETE bodies are often dropped); `ai_usage` rows are anonymized (`user_id = "deleted"`), not deleted,
so the app-wide daily AI quota stays correct; `requireAuth` now costs one indexed D1 read per request so access tokens of a deleted account stop working at once;
pending drafts/contexts are deleted but not exported.
Regression proof: skipping R2 cleanup fails the deletion test; removing the account check in `requireAuth` fails it too.
Checks: `pnpm check` PASS (272 tests). Runtime (`wrangler dev --port 8788`): export → delete without confirm 400 → 202 → profile 401 → refresh 401 → repeat 202.

Coordinator: verified `pnpm check` PASS (273 tests, 19 files) on 2026-12-18 after the backend run; moved to done.
