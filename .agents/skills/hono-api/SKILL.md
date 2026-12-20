---
name: hono-api
description: Build or change a LuyMate API endpoint with Hono, @hono/zod-openapi, Zod, JWT auth, Drizzle and D1 following project conventions. Use for any route, middleware or backend service work in apps/api.
---

# hono-api

## Purpose
Add endpoints that are validated, documented, user-scoped and tested.

## Activation criteria
New/changed route, service or repository under `apps/api/src/modules`.

## Required context
`apps/api/AGENTS.md`, `docs/api/API_CONTRACTS.md`, an existing module as the pattern (`src/modules/assistant`).

## Workflow
1. Define request/response with Zod in a `createRoute` (tags, `security: [{ bearerAuth: [] }]`, error responses).
2. Apply `requireAuth`; take `userId` from `c.var.userId` only.
3. Put logic in `<feature>.service.ts`, queries in `<feature>.repository.ts`; every query filters by `userId`.
4. Errors via `throw new AppError(status, 'CODE', message)`; foreign resources → 404.
5. Money: integer minor units + currency; use `src/lib/money.ts`. Dates: `src/lib/dates.ts`.
6. Tests in `apps/api/test/` with `makeClient`, `seedUser`, `resetData`: success, validation error, 401, cross-user 404.
7. Update `docs/api/API_CONTRACTS.md`.

## Project constraints
No raw SQL strings built from input; no secrets in code; Workers runtime APIs only (no Node-only modules without nodejs_compat support).

## Verification
`pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`; endpoint visible in `/openapi.json`.

## Deliverables
Route + service + repository + tests + contract doc update.
