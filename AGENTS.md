# LuyMate — engineering instructions (canonical)

This file is the single source of project instructions for every coding agent (Codex reads it
directly; Claude Code imports it from `CLAUDE.md`). Keep it short. Details live in `docs/` and
are read only when a task needs them.

## Project

Khmer-first AI personal finance assistant for Cambodia. Users track income, expenses, wallets,
budgets and savings by typing, speaking or photographing receipts, in Khmer, English or both.
Prototype stage: no production deployment, no real financial data. Stable context:
`docs/PROJECT_CONTEXT.md`. Current state and next step: `docs/HANDOFF.md`.

## Stack

- `apps/api` — Hono + TypeScript (strict) on Cloudflare Workers, Drizzle ORM + D1, R2 (reserved),
  Zod, JWT (HS256), `@hono/zod-openapi` + Swagger UI, `@google/genai`. Package manager: pnpm.
- `apps/mobile` — Flutter stable, Riverpod, GoRouter, Dio, Freezed/json_serializable, Drift,
  flutter_secure_storage, fl_chart, record, just_audio, image_picker, intl + gen-l10n. Managed by pub.
- AI: `gemini-3.5-flash-lite` (understanding), `gemini-3.8-flash-lite-tts` (speech). IDs come from
  env vars only. Mock provider is the default everywhere except an explicitly configured environment.

## Directories

| Path | Responsibility |
|---|---|
| `apps/api/src/modules/<feature>` | Feature routes, services, repositories (modular monolith) |
| `apps/api/src/ai` | Provider-independent AI layer: providers, services, prompts, schemas, tools, evaluation |
| `apps/api/src/lib` | Shared pure helpers: money, Khmer numbers, dates, audio, auth, errors |
| `apps/api/src/db` | Drizzle schema; SQL migrations in `apps/api/migrations` |
| `apps/mobile/lib/features/<feature>/{data,application,presentation}` | Feature-first Flutter code |
| `apps/mobile/lib/core` | Theme, money, network, config shared by features |
| `docs/` | Product, architecture, API, AI, decisions, handoff |
| `tickets/<status>/LM-XXX-*.md` | Work items; folder = status |
| `.agents/` | Canonical agent roles and skills (synced to `.claude/` and `.codex/`) |

## Rules that always apply

**Architecture.** Modular monolith. No microservices, Kubernetes, Redis, queues or new external
services. Add a module folder only when it has real code. No interface with one implementation
unless it is a vendor boundary (AI provider). Follow the file's existing style.

**Money.** Integer minor units only: USD = cents, KHR = whole riel. No floating point on money.
Never add USD to KHR without an explicit, user-requested conversion. Keep the original currency on
every transaction. Totals are per currency (`sumByCurrency`).

**Time.** Store UTC epoch milliseconds. User-facing days are `Asia/Phnom_Penh` (`local_date`).

**AI.** Model output is untrusted: validate every response with Zod, re-derive amounts from the
user's words (`parseMoneyText`), never guess currency/amount/wallet (ask instead), never let the model
write SQL or numbers shown to users, run only registered tools, and require explicit user
confirmation before any financial write (draft → `POST /assistant/confirm`, idempotent).
No real Gemini calls in automated tests or CI. Never log prompts, transcripts, audio or amounts.

**Khmer.** Khmer is the default locale. Every user-facing string exists in Khmer and English
(`apps/mobile/lib/l10n/*.arb`, API reply templates in `apps/api/src/ai/prompts/replies.ts`). Support
Khmer digits (០-៩), Khmer number words and mixed Khmer/English input. Test with real Khmer strings.

**Security.** User identity comes only from the verified JWT `sub`. Every query is scoped by user.
Return 404 (not 403) for other users' resources. Never read, print or commit secrets; `.dev.vars`
and `.env*` are git-ignored, examples hold placeholders only. Validate all input at the boundary.

## Commands

```bash
pnpm install                      # JS deps (root)
pnpm dev:api                      # wrangler dev on :8787 (local D1/R2)
pnpm --filter @luymate/api db:migrate:local && pnpm --filter @luymate/api db:seed:local
pnpm check                        # ai:check + lint + typecheck + test (API)
pnpm --filter @luymate/api db:generate   # after editing src/db/schema.ts
cd apps/mobile && flutter analyze && flutter test
```

## Definition of done

1. Acceptance criteria in the ticket are met and each is marked with evidence.
2. `pnpm check` passes (and `flutter analyze && flutter test` for mobile changes), or the ticket
   states exactly which check could not run and why.
3. New logic has a test that fails if the logic breaks (money, parsing, auth, limits especially).
4. Money, authorization and Khmer behaviour verified where touched.
5. Affected docs updated; `docs/HANDOFF.md` updated; ticket moved to the right folder.
6. Report results as PASS / FAIL / NOT VERIFIED with the command used. Never claim unrun checks.

## Agent collaboration

- Workflow: Understand → Plan → Implement → Verify → Review → Handoff (`docs/AI_WORKFLOW.md`).
- Small task: one implementer, no subagents. At most 3 concurrent agents; never two writers on the
  same files; give each writer an explicit file list; separate git worktrees for parallel tickets.
- Read `docs/HANDOFF.md` and the ticket first; do not rescan the whole repo.
- Role definitions: `.agents/roles/`. Skills: `.agents/skills/`. Edit those, then run
  `pnpm ai:sync` (CI runs `pnpm ai:check` to catch drift).
- No commits, pushes, deployments, paid API calls or billing changes without the user's approval.
- Branches (`docs/BRANCHING.md`): work on a feature branch from `development` and open the pull request into `development`.
  Never commit or push to `main`; it is production and changes only by a reviewed pull request from `development`.
  Experiments go to `sandbox`, which is never merged anywhere.
