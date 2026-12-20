---
name: project-bootstrap
description: Set up a fresh LuyMate checkout for local development (pnpm, local D1, .dev.vars, Flutter platform folders) and confirm it works. Use on a new machine, after cloning, or when local setup is broken.
---

# project-bootstrap

## Purpose
Get from clone to a running API and app with all checks green.

## Activation criteria
New clone or machine; `pnpm check` or `wrangler dev` fails for environment reasons; user asks to set up the project.

## Required context
`README.md` (Local development), `apps/mobile/README.md`. Do not read secret files.

## Workflow
1. Check tools: `node -v` (≥22), `pnpm -v`, `flutter --version`. Report missing ones; do not install or upgrade global tools without approval.
2. `pnpm install` at the root.
3. If `apps/api/.dev.vars` is missing, copy `.dev.vars.example` and generate a local secret: `openssl rand -hex 32` (never print it back).
4. `pnpm --filter @luymate/api db:migrate:local && pnpm --filter @luymate/api db:seed:local`.
5. Mobile (if Flutter exists): run the `flutter create … .` command in `apps/mobile/README.md`, then `flutter pub get`.
6. Run verification below.

## Project constraints
Mock AI provider only. No Cloudflare login, remote D1, deploy or paid API keys.

## Verification
`pnpm check`; `pnpm dev:api` then `curl -s localhost:8787/health` returns `"status":"ok"`; `cd apps/mobile && flutter analyze && flutter test`.

## Deliverables
Short setup report: each step PASS/FAIL/SKIPPED, missing prerequisites, exact commands for the user.
