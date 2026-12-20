---
name: implement-ticket
description: Implement a LuyMate ticket end to end: verify dependencies, plan briefly, implement, test, review, update docs and handoff. Use when the user says 'implement LM-XXX' or picks up a ready ticket.
---

# implement-ticket

## Purpose
Deliver one ticket to the Definition of Done with evidence.

## Activation criteria
User names a ticket ID or asks to continue the next ready ticket.

## Required context
The ticket file, `docs/HANDOFF.md`, scoped `AGENTS.md` for the app, only the source files the ticket lists.

## Workflow
1. Read the ticket; confirm dependencies are in `tickets/done/`. If not, stop and report.
2. Move the ticket to `tickets/in-progress/`; note it in `docs/HANDOFF.md` (Active ticket).
3. Find reusable code first (`rg` for helpers in `src/lib`, `lib/core`, existing modules).
4. Write a 3–6 line plan in the ticket. Use subagents only for independent review/QA or truly parallel parts.
5. Implement with tests (use `hono-api`, `flutter-feature`, `database-migration`, `gemini-integration` skills as relevant).
6. Run `verify-feature`. Fix failures (max 2 review→fix rounds, then report the blocker).
7. Request `code-review` (and `security-review` for auth/AI/upload/data changes); fix confirmed findings.
8. Fill Completion evidence in the ticket, move it to `tickets/review/` (or `done/` once review passes), and run `session-handoff`.

## Project constraints
Stay in scope; preserve user changes; no new dependencies, deploys, pushes or live AI calls without approval.

## Verification
All acceptance criteria marked MET with evidence; `pnpm check` and/or `flutter analyze && flutter test` PASS on the final version.

## Deliverables
Code + tests, updated docs, ticket with evidence, HANDOFF.md updated, concise completion report with recommended next ticket.
