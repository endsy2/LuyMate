# LM-081 — Home dashboard: today's spending per currency

| Field | Value |
|---|---|
| Ticket ID | LM-081 |
| Epic | EPIC 09 — Dashboard and Analytics |
| Priority | P0 |
| Size | S |
| Status | done |
| Recommended agents | flutter-engineer |
| Parallel with | — |

## Objective
Home shows real today totals and refreshes after a confirm.

## Background
Placeholder zeros today.

## Scope
- Repository + provider for /analytics/daily
- Invalidate after confirm

## Out of scope
- Charts

## Dependencies
- LM-080
- LM-011

## Acceptance criteria
- [x] Totals render as ១២,០០០ ៛ / $២.០០ in km (widget test)
- [x] Confirm in assistant refreshes home without restart

## Technical requirements
- —
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/features/home/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Totals render as ១២,០០០ ៛ / $២.០០ in km | `apps/mobile/test/widget_test.dart` "home shows today per currency with Khmer digits…" | MET |
| Confirm in assistant refreshes home without restart | controller invalidates `dailySummaryProvider` (test "confirm is sent once…" checks a reload); runtime: after confirming en-001, home showed $២.០០ and ២០,០០០ ៛ without restart | MET |

Also: localized error + retry (test), pull-to-refresh. Files: `lib/features/home/data/analytics_repository.dart`, `home_screen.dart`.
Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (31/31). Runtime: emulator `luymate_pixel` + local API (mock AI), driven with adb.
