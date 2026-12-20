# LM-062 — Voice accuracy evaluation with fictional recordings

| Field | Value |
|---|---|
| Ticket ID | LM-062 |
| Epic | EPIC 07 — Khmer Voice Input |
| Priority | P1 |
| Size | M |
| Status | backlog |
| Recommended agents | ai-engineer, qa-engineer |
| Parallel with | — |

## Objective
Know real Khmer speech accuracy before the pilot.

## Background
Text eval exists; audio does not.

## Scope
- 20+ consented fictional recordings (varied speakers, noise)
- Extend eval runner for audio
- Record accuracy

## Out of scope
- —

## Dependencies
- LM-052
- LM-060

## Acceptance criteria
- [ ] Audio results added to docs/ai/evaluation.md
- [ ] Recordings stored outside git or with consent documented

## Technical requirements
- No real personal finances in recordings

## Testing requirements
- eval:gemini with audio

## Expected files
- `apps/api/src/ai/evaluation/**`
- `docs/ai/evaluation.md`

## Risks
- Paid calls require approval

## Completion evidence
_Not started._
