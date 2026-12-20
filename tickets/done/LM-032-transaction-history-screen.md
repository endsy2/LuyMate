# LM-032 — Transaction history screen

| Field | Value |
|---|---|
| Ticket ID | LM-032 |
| Epic | EPIC 04 — Transaction Management |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | flutter-engineer |
| Parallel with | — |

## Objective
Users browse past transactions grouped by Phnom Penh day.

## Background
—

## Scope
- Infinite list, grouping, filters

## Out of scope
- Search

## Dependencies
- LM-030
- LM-011

## Acceptance criteria
- [x] Groups by `localDate`; totals per currency per day never mixed (widget test)

## Technical requirements
- —
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/transactions/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Groups by localDate; per-currency day totals never mixed | `screens_test.dart` "groups by localDate with per-currency day totals…" (`១២,០០០ ៛ · $២.០០`; income excluded) + `dayExpenseTotals` unit test; runtime: ២០២៦-១២-១៨ ២៥,០០០ ៛ · $២.០០ | MET |
| Infinite list | cursor paging; loads more when the first page cannot scroll (bug found by the test, fixed) | MET |

Edit (tap) and delete (swipe + confirm) refresh all money views. Delete also works without swiping: a named screen-reader action and a long press, both ask first (added 2026-12-19, test in `screens_test.dart`). Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit). Runtime: emulator `luymate_pixel` + local API (mock AI), driven with adb.
