@AGENTS.md

## Claude Code notes

- `AGENTS.md` above is canonical; do not duplicate its rules here.
- Project subagents live in `.claude/agents/` and skills in `.claude/skills/`; both are generated
  from `.agents/` by `pnpm ai:sync`. Edit `.agents/`, never the generated copies.
- Invoke a skill with `/<skill-name>` (e.g. `/implement-ticket LM-004`); delegate with
  "Use the backend-engineer subagent to …".
