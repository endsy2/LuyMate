# LM-101 — Savings goals UI

| Field | Value |
|---|---|
| Ticket ID | LM-101 |
| Epic | EPIC 11 — Savings Goals |
| Priority | P2 |
| Size | M |
| Status | done |
| Recommended agents | flutter-engineer |
| Parallel with | — |

## Objective
Users create goals and track progress.

## Background
—

## Scope
- List/detail/contribute

## Out of scope
- —

## Dependencies
- LM-100

## Acceptance criteria
- [x] Progress bar and amounts per goal currency

## Technical requirements
- —
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/savings/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Progress bar and amounts per goal currency | `budgets_goals_test.dart` "LM-101…" ($៣០០.០០ of $១,២០០.០០, bar 0.25) | MET |

Contribute only from wallets in the goal's currency, idempotent clientId. Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
