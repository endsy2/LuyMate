# LM-002 — AI development environment (Claude Code + Codex)

| Field | Value |
|---|---|
| Ticket ID | LM-002 |
| Epic | EPIC 01 — Project Foundation |
| Priority | P0 |
| Size | M |
| Status | done |
| Recommended agents | architect, devops-engineer |
| Parallel with | — |

## Objective
Shared instructions, 10 role agents, 16 skills, project memory docs and ticket workflow for both coding agents.

## Background
Requested on 2026-12-18 to keep both tools consistent and cheap on tokens.

## Scope
- AGENTS.md (canonical) + CLAUDE.md import + scoped app instructions
- `.agents/roles` → `.claude/agents`, `.codex/agents`
- `.agents/skills` (Codex native) → `.claude/skills`
- `scripts/sync-ai-config.mjs` + `pnpm ai:check` in CI
- docs/* memory files, ticket template

## Out of scope
- Global configuration changes

## Dependencies
- None

## Acceptance criteria
- [x] `pnpm ai:check` passes
- [x] Generated TOML parses and has name/description/developer_instructions
- [x] Claude Code lists project skills

## Technical requirements
- docs/AI_WORKFLOW.md

## Testing requirements
- `pnpm ai:check`

## Expected files
- `AGENTS.md`
- `CLAUDE.md`
- `.agents/**`
- `.claude/**`
- `.codex/**`
- `docs/*.md`
- `tickets/**`

## Risks
- Codex per-agent read-only sandbox unsupported (documented)

## Completion evidence
See docs/HANDOFF.md → Validation for the discovery evidence and commands.
