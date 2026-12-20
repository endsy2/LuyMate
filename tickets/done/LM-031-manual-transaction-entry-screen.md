# LM-031 — Manual transaction entry screen

| Field | Value |
|---|---|
| Ticket ID | LM-031 |
| Epic | EPIC 04 — Transaction Management |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | ui-ux-designer, flutter-engineer |
| Parallel with | — |

## Objective
Users can add income/expense without AI.

## Background
Fallback when AI is unavailable (US-22).

## Scope
- Amount keypad (integer minor units), currency from wallet, category picker, date

## Out of scope
- Receipts

## Dependencies
- LM-030
- LM-041

## Acceptance criteria
- [x] Entering 4.50 in a USD wallet sends amountMinor 450 (unit test)
- [x] KHR input rejects decimals
- [x] Offered from assistant errors AI_UNAVAILABLE/AI_QUOTA_EXHAUSTED

## Technical requirements
- No double parsing; use string → minor units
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
| 4.50 in a USD wallet sends amountMinor 450 | `screens_test.dart` "4.50 in a USD wallet sends amountMinor 450" | MET |
| KHR input rejects decimals | test "KHR input rejects decimals"; keypad offers a decimal point only for USD | MET |
| Offered from assistant errors AI_UNAVAILABLE/AI_QUOTA_EXHAUSTED | assistant test "AI unavailable or out of quota offers manual entry" → /transactions/new | MET |

Idempotent: one clientId per form (retries cannot duplicate); offline saves go to the outbox (LM-121); currency change clears the typed amount. Phnom Penh "today", no future dates. Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit). Runtime: emulator `luymate_pixel` + local API (mock AI), driven with adb. Saved 5,000 ៛ food → home went ២០,០០០ ៛ → ២៥,០០០ ៛.
