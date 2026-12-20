# LM-092 — Budget screens and alerts

| Field | Value |
|---|---|
| Ticket ID | LM-092 |
| Epic | EPIC 10 — Budget Management |
| Priority | P2 |
| Size | M |
| Status | done |
| Recommended agents | ui-ux-designer, flutter-engineer |
| Parallel with | — |

## Objective
Create budgets and see progress.

## Background
—

## Scope
- Budget list/edit
- 80%/100% indicators

## Out of scope
- Push notifications

## Dependencies
- LM-090

## Acceptance criteria
- [x] Progress per currency
- [x] Over-budget visually distinct and accessible

## Technical requirements
- —
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/budgets/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Progress per currency | `apps/mobile/test/features/screens/budgets_goals_test.dart` (KHR and USD budgets, amounts in their own currency) | MET |
| Over-budget distinct and accessible | same test: colour + icon + words (លើសថវិកា), semantics label; 80 % "near" level (integer maths test) | MET |

Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit). Runtime: emulator `luymate_pixel` + local API (mock AI), driven with adb. Budgets screen loads from the server (empty state).
