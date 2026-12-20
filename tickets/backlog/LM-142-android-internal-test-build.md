# LM-142 — Android internal test build

| Field | Value |
|---|---|
| Ticket ID | LM-142 |
| Epic | EPIC 15 — Testing and Release |
| Priority | P1 |
| Size | M |
| Status | backlog |
| Recommended agents | devops-engineer, flutter-engineer |
| Parallel with | — |

## Objective
Signed APK/AAB for pilot testers.

## Background
—

## Scope
- Versioning, signing config via local keystore (not committed)

## Out of scope
- Play Store listing

## Dependencies
- LM-004
- LM-141

## Acceptance criteria
- [ ] Release build installs on a physical Android device
- [ ] Keystore never committed

## Technical requirements
- —

## Testing requirements
- `flutter build apk --release`

## Expected files
- `apps/mobile/android/**`

## Risks
- —

## Completion evidence
_Not started._
