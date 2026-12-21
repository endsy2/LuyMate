# Decisions log

Newest first. One entry per decision: context → decision → consequences. Long-form ADRs go in `decisions/`.

## D-010 — 2026-12-20 — Production sign-in: phone number + SMS one-time code (user decision)
Chosen by the user over Google sign-in and email links: phone numbers are what Cambodian users expect, and an
account can be recovered on a new device with the same number. Cost: every code is a paid SMS, so the SMS provider
is a vendor boundary (mock by default, like the AI provider) and no paid provider is wired in until the user picks
one and approves its cost. Privacy: store the phone number in E.164 form; codes are hashed, expire after 5 minutes,
allow 5 attempts, and are rate-limited per number and per IP. Implementation not started (LM-014).

## D-009 — 2026-12-18 — Canonical agent config in `.agents/`, generated copies for each tool
Claude Code and Codex read different locations and formats. Roles (`.agents/roles/*.md`) and skills
(`.agents/skills/*/SKILL.md`) are the single source; `scripts/sync-ai-config.mjs` generates `.claude/agents/*.md`,
`.codex/agents/*.toml` and `.claude/skills/**`. CI runs `pnpm ai:check`. Codex reads `.agents/skills` natively.
Consequence: never edit generated files; Codex custom agents cannot enforce read-only sandboxes per agent.

## D-008 — 2026-12-18 — Deterministic reply templates instead of model-written replies
Users must never see a number the model invented. Replies are Khmer/English templates filled with backend values
(`src/ai/prompts/replies.ts`). Saves output tokens. Consequence: replies are less conversational; revisit for
HELP/UNKNOWN only.

## D-007 — 2026-12-18 — One structured-output call instead of multi-turn function calling
The model returns one JSON object (intent + extracted transactions + query) validated by Zod; the backend maps the
intent to a registered tool (`src/ai/tools/registry.ts`). One round trip per request keeps cost and latency low and
keeps tool execution under backend control. Consequence: tools are not offered to the model as function
declarations yet; the registry is ready if multi-step reasoning becomes necessary.

## D-006 — 2026-12-18 — Amounts re-derived from the user's words
The model copies the verbatim money span (`amountText`); `parseMoneyText` computes the amount (Khmer digits,
number words, `$`, `៛`, cents). If the model's own reading disagrees, or currency is not stated, the assistant asks.

## D-005 — 2026-12-18 — Drafts + idempotent confirmation for every AI-initiated write
`assistant_drafts` holds validated items (15-minute TTL). `POST /assistant/confirm` inserts transactions with
deterministic ids (`<draftId>_<i>`) and `ON CONFLICT DO NOTHING` in one D1 batch, so retries never duplicate.

## D-004 — 2026-12-18 — Daily AI limits counted in D1
No Redis/KV counters. Per-user and app-wide daily limits count `ai_usage` rows. Known ceiling: concurrent requests
can overshoot slightly (see `KNOWN_ISSUES.md`); move to a Durable Object counter if needed.

## D-003 — 2026-12-18 — Money as integer minor units, dates as UTC ms + Phnom Penh local date
Avoids float errors and timezone drift; `local_date` makes daily/monthly grouping a simple indexed range query.

## D-002 — 2026-12-18 — Test runner: `@cloudflare/vitest-plugin` with Vitest 4.1, TypeScript 6.0
`@cloudflare/vitest-pool-workers` is deprecated (renamed). `typescript-eslint` supports TypeScript < 6.1, so
TypeScript is pinned to `~6.0` even though 7.x is the latest tag.

## D-001 — 2026-12-18 — Modular monolith on Cloudflare Workers + D1, Flutter client
Lowest cost and operational load for a prototype; matches the requested stack.
