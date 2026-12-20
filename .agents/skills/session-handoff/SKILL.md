---
name: session-handoff
description: Update docs/HANDOFF.md (and the ticket) so the next Claude Code or Codex session can continue without re-discovery. Use at the end of every work session or before switching agents.
---

# session-handoff

## Purpose
Preserve context between sessions and tools cheaply.

## Activation criteria
End of a session, before handing work to another agent/tool, or when the user asks for status.

## Required context
`docs/HANDOFF.md`, the active ticket, `git status`.

## Workflow
1. Update `docs/HANDOFF.md`: Active ticket, Completed this session, Remaining tasks, Blockers, Verification results (commands + PASS/FAIL/NOT VERIFIED), Next recommended step.
2. Record confirmed bugs/tech debt in `docs/KNOWN_ISSUES.md`; decisions in `docs/DECISIONS.md`.
3. Update the ticket's Completion evidence and move it to the correct folder.
4. Mention uncommitted changes (`git status --short`) without committing.

## Project constraints
Facts only; no secrets, tokens, real user data or raw model transcripts. Keep HANDOFF.md under ~150 lines (move history to ticket files).

## Verification
HANDOFF.md reflects the actual repo state; every claim has evidence or is labelled NOT VERIFIED.

## Deliverables
Updated HANDOFF.md, KNOWN_ISSUES.md/DECISIONS.md if needed, ticket status.
