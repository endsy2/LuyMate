# LM-007 — Enable dart format gate and first GitHub CI run

| Field | Value |
|---|---|
| Ticket ID | LM-007 |
| Epic | EPIC 01 — Project Foundation |
| Priority | P1 |
| Size | S |
| Status | done |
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
- [x] Both CI jobs pass on GitHub for the default branch
- [x] No real Gemini calls in CI logs
- [x] `pnpm ai:check` runs in CI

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

**Done 2026-12-21.** First GitHub CI run on `main` (commit 6b23751): PASS. API job (ai:check, format, lint, typecheck,
tests) 56 s, Mobile job (pub get, dart format gate, analyze, test) 1 m 45 s.
https://github.com/endsy2/LuyMate/actions/runs/50761871651. Note: GitHub warns that actions/checkout@v4, setup-node@v4 and
pnpm/action-setup@v4 target Node 20 (deprecated); bump them when newer major versions are available.
