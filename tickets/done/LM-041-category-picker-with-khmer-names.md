# LM-041 — Category picker with Khmer names

| Field | Value |
|---|---|
| Ticket ID | LM-041 |
| Epic | EPIC 05 — Category Management |
| Priority | P1 |
| Size | S |
| Status | done |
| Recommended agents | flutter-engineer |
| Parallel with | — |

## Objective
Reusable picker used by manual entry and preview editing.

## Background
—

## Scope
- Picker widget

## Out of scope
- —

## Dependencies
- LM-040

## Acceptance criteria
- [x] Shows Khmer names in km locale and English in en (widget test)

## Technical requirements
- —
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/categories/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Khmer names in km, English in en | `screens_test.dart` "shows km/en names, only for the requested kind, including custom ones" | MET |

Also: create a custom category from the picker (POST /categories). Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
