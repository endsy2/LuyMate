# LuyMate (working name)

Khmer-first AI personal finance assistant for Cambodia. Track income, expenses, wallets, budgets and savings by
typing, speaking or photographing receipts — in Khmer, English or both — with USD and KHR kept strictly separate.

> Prototype. No production deployment, no real financial data. AI runs on a free mock provider unless you
> explicitly configure Gemini.

## Repository layout

```
apps/api       Hono + TypeScript on Cloudflare Workers (D1, R2, Drizzle, Zod, JWT, OpenAPI, Gemini)
apps/mobile    Flutter app (Riverpod, GoRouter, Dio, Drift, gen-l10n km/en)
docs/          Product, architecture, API, AI, decisions, handoff
tickets/       LM-XXX work items; folder = status
scripts/       Repo tooling (agent config sync)
.agents/       Canonical agent roles and skills (synced to .claude/ and .codex/)
AGENTS.md      Engineering rules for all coding agents (CLAUDE.md imports it)
```

## Prerequisites

| Tool | Version used | Needed for |
|---|---|---|
| Node.js | 24.x (≥ 22) | API, tooling |
| pnpm | 12.x | JS workspace |
| Flutter (stable) | 3.50.1 (Dart 3.14.0) | Mobile app |
| Android Studio / SDK | — | Android emulator |
| Xcode | — (macOS, optional) | iOS simulator |

Wrangler, TypeScript, Vitest, ESLint and Prettier are project dev dependencies; no global install is needed.

## Local development

```bash
pnpm install

# API secrets for local dev (git-ignored). Generates a random local JWT secret.
cp apps/api/.dev.vars.example apps/api/.dev.vars
sed -i '' "s/^JWT_SECRET=.*/JWT_SECRET=$(openssl rand -hex 32)/" apps/api/.dev.vars   # macOS; drop '' on Linux

# Local D1: apply migrations and fictional seed data
pnpm --filter @luymate/api db:migrate:local
pnpm --filter @luymate/api db:seed:local

# Run the API on http://localhost:8787  (Swagger UI: /docs, OpenAPI: /openapi.json)
pnpm dev:api
```

Try the assistant (mock AI) in another terminal:

```bash
cd apps/api
TOKEN=$(JWT_SECRET=$(sed -n 's/^JWT_SECRET=//p' .dev.vars) pnpm exec tsx scripts/dev-token.ts)
curl -s localhost:8787/api/v1/assistant/chat -H "authorization: Bearer $TOKEN" \
  -H 'content-type: application/json' -d '{"message":"ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ"}'
```

The response is a preview with a `draft.id`; confirm it with `POST /api/v1/assistant/confirm {"draftId": "..."}`.
Instead of the dev token you can sign in the way the app does: `POST /api/v1/auth/register-device {"deviceId": "<uuid>"}`
returns an `accessToken` for a new user with one riel and one dollar cash wallet.
The mock understands the sentences in `apps/api/src/ai/evaluation/fixtures/dataset.json`.

### Mobile

```bash
cd apps/mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8787   # Android emulator → local API
```

## Checks

```bash
pnpm check                         # agent-config drift + Prettier + ESLint + tsc + Vitest (API)
(cd apps/mobile && flutter analyze && flutter test)
scripts/e2e.sh                     # vertical slice on a running Android emulator (mock AI)
```

API tests run inside workerd with a local D1 and the mock AI provider; they never call Gemini.
Real model evaluation is opt-in and paid:
`RUN_GEMINI_EVAL=1 GEMINI_API_KEY=... pnpm --filter @luymate/api eval:gemini`.

## Using real Gemini locally (optional)

Add `GEMINI_API_KEY=...` and `AI_PROVIDER=gemini` to `apps/api/.dev.vars`. Model IDs default to
`gemini-3.5-flash-lite` and `gemini-3.8-flash-lite-tts` (override with `GEMINI_MODEL` / `GEMINI_TTS_MODEL`).
Daily limits and switches are described in `docs/ai/cost-management.md`.

## Working with coding agents

Read `docs/AI_WORKFLOW.md`. In short:
- Claude Code: `/implement-ticket LM-XXX`, "use the backend-engineer subagent to …".
- Codex: `$implement-ticket LM-XXX`, "have code-reviewer review the diff".
- Edit agent roles/skills only in `.agents/`, then `pnpm ai:sync`.

## Documentation map

| Need | File |
|---|---|
| Current status / next step | `docs/HANDOFF.md` |
| Product requirements, stories | `docs/product/PRD.md`, `docs/product/USER_STORIES.md` |
| Roadmap, backlog, order | `docs/ROADMAP.md` |
| Architecture | `docs/ARCHITECTURE.md`, `docs/architecture/SYSTEM_DESIGN.md`, `docs/architecture/DATABASE_DESIGN.md` |
| API | `docs/api/API_CONTRACTS.md` |
| AI | `docs/ai/*.md` |
| Decisions, known issues, testing | `docs/DECISIONS.md`, `docs/KNOWN_ISSUES.md`, `docs/TESTING.md` |
