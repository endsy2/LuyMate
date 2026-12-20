# AI development workflow (Claude Code + Codex)

## Files each tool reads
| Purpose | Canonical source | Claude Code | Codex |
|---|---|---|---|
| Project instructions | `AGENTS.md` (+ `apps/*/AGENTS.md`) | `CLAUDE.md` imports `@AGENTS.md`; nested `apps/*/CLAUDE.md` import the scoped file | reads `AGENTS.md` files root → cwd |
| Subagents / custom agents | `.agents/roles/*.md` | `.claude/agents/*.md` (generated) | `.codex/agents/*.toml` (generated) |
| Skills | `.agents/skills/*/SKILL.md` | `.claude/skills/*` (generated copy) | `.agents/skills/*` (native) |
| Shared memory | `docs/HANDOFF.md`, `docs/DECISIONS.md`, `docs/KNOWN_ISSUES.md`, tickets | same | same |

Edit only canonical files, then `pnpm ai:sync`. CI fails on drift (`pnpm ai:check`).

## Workflow: Understand → Plan → Implement → Verify → Review → Handoff
1. **Understand** — read `docs/HANDOFF.md` and the ticket; read only the files the ticket names. No repo-wide scans.
2. **Plan** — small task: 3–6 lines in the ticket. Larger: `plan-feature` skill (architect role for design review).
   EGM is manual: suggest it for new systems or risky state logic; the user starts it.
3. **Implement** — one implementer by default (`implement-ticket`). Parallel only for independent work.
4. **Verify** — `verify-feature`: `pnpm check`, Flutter checks, runtime check. Evidence per acceptance criterion.
5. **Review** — `code-review` for every non-trivial change; add `security-review` for auth/AI/uploads/data;
   `ui-review` for screens. Findings must be actionable; fix confirmed ones (max 2 review→fix rounds, then report).
6. **Handoff** — `session-handoff`: update `docs/HANDOFF.md`, ticket evidence, folder status.

## Choosing agents
| Task | Agents |
|---|---|
| Small fix | one implementer (backend-engineer or flutter-engineer), then code-reviewer |
| API feature | backend-engineer (+ database-engineer for schema) → qa-engineer → code-reviewer |
| Mobile feature | (ui-ux-designer spec) → flutter-engineer → qa-engineer → code-reviewer |
| AI change | ai-engineer → qa-engineer → code-reviewer + security-reviewer |
| Cross-cutting design | architect first, then the implementers it lists |
| CI/config | devops-engineer → code-reviewer |

## Concurrency rules
- At most **3** concurrent agents; at most 2 writers.
- **Never** two agents writing the same file. Every writer brief lists the files it owns.
- Parallel tickets from different sessions/tools: one git worktree per ticket
  (`git worktree add ../luymate-LM-050 -b lm-050`), then one **integrator** merges results and runs `pnpm check`.
- Agents never spawn agents. Pass findings forward instead of re-exploring.
- No ticket reaches `done/` without verification evidence.

## Claude Code usage
- Skills: `/implement-ticket LM-004`, `/verify-feature`, `/session-handoff`.
- Subagents: "Use the security-reviewer subagent on apps/api/src/lib/auth.ts". Read-only roles get only Read/Grep/Glob.
- Project agents named like your personal ones (e.g. `architect`, `code-reviewer`) take precedence in this repo;
  your files in `~/.claude/agents/` are untouched.

## Codex usage
- Skills: type `$implement-ticket LM-004` or pick from `/skills`.
- Custom agents: "Have backend-engineer implement LM-020; then have code-reviewer review the diff."
  Codex custom agents inherit the parent sandbox (per-agent read-only is not supported); read-only roles say so in
  their instructions.
- Hand-off between tools happens through `docs/HANDOFF.md` and the ticket, never through chat history.

## Token economy
- Auto-loaded instructions stay short (`AGENTS.md` < 8 KB); details are in docs read on demand.
- Skills hold workflows; long references belong in a skill's `references/` folder, loaded only when needed.
- Reuse `docs/HANDOFF.md` instead of rescanning; quote `file:line` instead of pasting files.
