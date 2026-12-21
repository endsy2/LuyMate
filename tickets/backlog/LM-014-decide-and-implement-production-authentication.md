# LM-014 — Decide and implement production authentication

| Field | Value |
|---|---|
| Ticket ID | LM-014 |
| Epic | EPIC 02 — Authentication and User Profile |
| Priority | P2 |
| Size | L |
| Status | backlog |
| Recommended agents | architect, security-reviewer, backend-engineer |
| Parallel with | — |

## Objective
Accounts survive reinstall and device change.

## Background
Device registration is prototype-only.

## Scope
- Decision record (phone OTP vs Google vs email link) with cost/privacy trade-offs
- Implementation after user decision

## Out of scope
- —

## Dependencies
- LM-010

## Acceptance criteria
- [x] Decision recorded in docs/DECISIONS.md with user approval (D-010, phone + SMS OTP, 2026-12-20)
- [ ] Account can be recovered on a new device (test plan)

## Technical requirements
- No paid SMS provider without approval

## Testing requirements
- Per chosen design

## Expected files
- `apps/api/src/modules/auth/**`
- `docs/DECISIONS.md`

## Risks
- Product decision required (blocking)

## Completion evidence
_2026-12-20: decision recorded (D-010). Implementation not started: needs an SMS provider choice and cost approval; build against a mock SMS sender first._
