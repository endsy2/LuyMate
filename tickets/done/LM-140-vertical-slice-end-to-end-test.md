# LM-140 — Vertical slice end-to-end test

| Field | Value |
|---|---|
| Ticket ID | LM-140 |
| Epic | EPIC 15 — Testing and Release |
| Priority | P0 |
| Size | M |
| Status | done |
| Recommended agents | qa-engineer |
| Parallel with | — |

## Objective
Automated proof of Milestone 1 from recording to spoken confirmation.

## Background
Milestone gate.

## Scope
- API integration test of the full sequence
- Flutter integration_test against a local API (mock AI)

## Out of scope
- Real Gemini

## Dependencies
- LM-060
- LM-071
- LM-081
- LM-130

## Acceptance criteria
- [x] Test covers: voice upload → preview → confirm → daily total updated → audio returned
- [x] Runs locally with one documented command
- [x] Results recorded in HANDOFF.md

## Technical requirements
- No paid calls

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`
- `cd apps/mobile && flutter test integration_test`

## Expected files
- `apps/api/test/vertical-slice.test.ts`
- `apps/mobile/integration_test/**`

## Risks
- Emulator flakiness

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Voice upload → preview → confirm → daily total → audio | API: `apps/api/test/vertical-slice.test.ts`; app: `apps/mobile/integration_test/vertical_slice_test.dart` on an Android emulator against a local API | MET |
| One documented command | `scripts/e2e.sh` (docs/TESTING.md); isolated database, stops its own server | MET |
| Results recorded in HANDOFF.md | yes | MET |
| No paid calls | `AI_PROVIDER:mock` forced by the script | MET |

The microphone and audio player are replaced by fakes in the device test; sign-in, upload, preview, confirm and totals are real.
Result 2026-12-19: PASS (exit 0). Dependency LM-130 is in review (see that ticket).
