# LM-007 — Enable dart format gate and first GitHub CI run

| Field | Value |
|---|---|
| Ticket ID | LM-007 |
| Epic | EPIC 01 — Project Foundation |
| Priority | P1 |
| Size | S |
| Status | review |
| Recommended agents | devops-engineer |
| Parallel with | — |

## Objective
CI runs green on GitHub for both API and mobile jobs, including the format gate.

## Background
CI has never run (no remote) and the dart format step is disabled (KI-09).

## Scope
- Add `dart format --output=none --set-exit-if-changed lib test` step
- Push to a GitHub remote (user-approved) and fix CI-only failures

## Out of scope
- Release pipelines

## Dependencies
- LM-004

## Acceptance criteria
- [ ] Both CI jobs pass on GitHub for the default branch
- [ ] No real Gemini calls in CI logs
- [ ] `pnpm ai:check` runs in CI

## Technical requirements
- Pin action major versions

## Testing requirements
- CI run URL recorded in evidence

## Expected files
- `.github/workflows/ci.yml`

## Risks
- Hosted runner differences

## Completion evidence
PARTIAL 2026-12-19: the `dart format` gate is enabled in `.github/workflows/ci.yml` and passes locally. The first GitHub run is blocked: no remote, no push approval.
