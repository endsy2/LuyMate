---
name: database-migration
description: Change the LuyMate D1 schema safely with Drizzle: edit schema, generate SQL migration, protect financial integrity, apply locally and test. Use for any table, column, index or constraint change.
---

# database-migration

## Purpose
Evolve the schema without breaking data or money rules.

## Activation criteria
Any edit to `apps/api/src/db/schema.ts` or new seed/reference data.

## Required context
`docs/architecture/DATABASE_DESIGN.md`, `apps/api/src/db/schema.ts`, latest files in `apps/api/migrations/`.

## Workflow
1. Edit `src/db/schema.ts`: money = `integer` minor units + `currency`; timestamps = UTC ms integer; add `user_id` + index for user data; CHECK/UNIQUE for invariants.
2. `pnpm --filter @luymate/api db:generate --name <change>`; read the SQL. For data/seed changes use `drizzle-kit generate --custom`.
3. Never edit an already-applied migration; add a new one.
4. `pnpm --filter @luymate/api db:migrate:local`.
5. Add/adjust tests (migrations apply automatically in the test pool).
6. Update `DATABASE_DESIGN.md`.

## Project constraints
Additive changes preferred; destructive changes need a written migration plan and user approval. No remote D1 commands.

## Verification
`pnpm --filter @luymate/api test` passes; `db:migrate:local` succeeds on a fresh `.wrangler` state.

## Deliverables
Schema diff, migration SQL, tests, updated DATABASE_DESIGN.md.
