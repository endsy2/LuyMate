# LM-013 — Persist language choice and sync with profile

| Field | Value |
|---|---|
| Ticket ID | LM-013 |
| Epic | EPIC 02 — Authentication and User Profile |
| Priority | P2 |
| Size | S |
| Status | done |
| Recommended agents | flutter-engineer |
| Parallel with | — |

## Objective
The selected language survives restarts and matches the profile.

## Background
Locale is in-memory today.

## Scope
- Store locale locally; PATCH profile when online

## Out of scope
- —

## Dependencies
- LM-012
- LM-011

## Acceptance criteria
- [x] Restarting the app keeps the chosen language (widget test with fake storage)
- [x] Changing language calls PATCH /users/me

## Technical requirements
- —
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/settings/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Restart keeps the chosen language | `apps/mobile/test/features/screens/screens_test.dart` "restarting keeps the chosen language" (stored locale en → app starts in English) | MET |
| Changing language calls PATCH /users/me | test "changing language saves it and calls PATCH /users/me"; offline → still applied locally (test) | MET |

Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
