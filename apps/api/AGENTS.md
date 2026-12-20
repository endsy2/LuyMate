# apps/api — scoped instructions

Applies in addition to the root `AGENTS.md`.

- Layout: `src/modules/<feature>/{<feature>.routes.ts,*.service.ts,*.repository.ts}`; shared pure code in
  `src/lib`; AI code only under `src/ai`. Routes use `@hono/zod-openapi` `createRoute` so `/openapi.json` stays complete.
- Config comes from `c.var.config` (validated by `src/env.ts`). Add new vars to `configSchema`,
  `wrangler.jsonc` (non-secret) or `.dev.vars.example` (secret placeholder), and `docs/ai/model-configuration.md` if AI-related.
- Errors: throw `AppError(status, CODE, message)`; never return raw exceptions.
- DB: edit `src/db/schema.ts`, run `pnpm db:generate`, commit the SQL migration. Never edit applied migrations.
  Money columns are `integer` minor units + `currency`; every user table has `user_id` and every query filters by it.
- Tests run in workerd with a local D1 (`pnpm test`); use `test/helpers.ts` (`makeClient`, `seedUser`, `resetData`)
  and the `MockProvider`. Real Gemini evaluation is opt-in: `RUN_GEMINI_EVAL=1 GEMINI_API_KEY=… pnpm eval:gemini`.
- Checks: `pnpm lint && pnpm typecheck && pnpm test` (from `apps/api`).
