# LM-022 — Wallet list and create screens

| Field | Value |
|---|---|
| Ticket ID | LM-022 |
| Epic | EPIC 03 — Wallet Management |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | ui-ux-designer, flutter-engineer |
| Parallel with | — |

## Objective
Users manage wallets in the app.

## Background
—

## Scope
- List with balances per currency
- Create/rename/archive

## Out of scope
- —

## Dependencies
- LM-021
- LM-011

## Acceptance criteria
- [x] Balances show currency symbol and correct minor-unit formatting (widget test)
- [x] Validation messages in Khmer

## Technical requirements
- Money via `Money`
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/wallets/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Balances show symbol and minor-unit formatting | `apps/mobile/test/features/screens/screens_test.dart` "balances show symbol…" (១២,០០០ ៛, $១.០០); runtime: default wallets listed with balances from the server | MET |
| Validation messages in Khmer | test "validation messages are in Khmer" (name, riel decimals) | MET |
| Create/rename/archive | wallet dialog (create with currency + opening balance; rename), archive/restore menu; double-tap safe (review fix + test) | MET |

Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit). Runtime: emulator `luymate_pixel` + local API (mock AI), driven with adb.
