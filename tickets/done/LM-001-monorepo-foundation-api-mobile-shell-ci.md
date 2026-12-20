# LM-001 — Monorepo foundation (API + mobile shell + CI)

| Field | Value |
|---|---|
| Ticket ID | LM-001 |
| Epic | EPIC 01 — Project Foundation |
| Priority | P0 |
| Size | L |
| Status | done |
| Recommended agents | architect, backend-engineer, devops-engineer |
| Parallel with | — |

## Objective
A runnable monorepo: Hono/Workers API with D1/R2 bindings, health check, env validation, tests, CI, Flutter shell.

## Background
Initial project setup requested on 2026-12-18.

## Scope
- pnpm workspace, Wrangler config, Drizzle + local D1 migrations, R2 binding
- GET /health, OpenAPI + Swagger UI
- Zod env validation, `.dev.vars.example`
- ESLint, Prettier, Vitest (workerd)
- GitHub Actions
- Flutter shell sources (km/en)

## Out of scope
- Native Flutter folders (LM-004)
- Auth endpoints (LM-010)

## Dependencies
- None

## Acceptance criteria
- [x] `pnpm check` passes
- [x] `GET /health` returns `status: ok` with local D1
- [x] README documents local commands

## Technical requirements
- See README and docs/ARCHITECTURE.md

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/**`
- `apps/mobile/**`
- `.github/workflows/ci.yml`
- `README.md`

## Risks
- Flutter unverified locally (KI-01)

## Completion evidence
- PASS `pnpm check` (ai:check, Prettier, ESLint, tsc, Vitest 117/117) — 2026-12-18
- PASS runtime: `wrangler dev` → `curl /health` → `{"status":"ok","database":"ok"}`; `/docs` 200, `/openapi.json` 200
- NOT VERIFIED: `flutter analyze`, `flutter test` (Flutter SDK not installed) → LM-004
- NOT VERIFIED: GitHub Actions run (no remote) → LM-007
