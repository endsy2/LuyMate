# LM-082 — Monthly category breakdown chart

| Field | Value |
|---|---|
| Ticket ID | LM-082 |
| Epic | EPIC 09 — Dashboard and Analytics |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | backend-engineer, flutter-engineer |
| Parallel with | — |

## Objective
Monthly spend by category per currency with fl_chart.

## Background
—

## Scope
- /analytics/monthly
- Chart per currency

## Out of scope
- —

## Dependencies
- LM-080

## Acceptance criteria
- [x] Separate chart/series per currency; never combined
- [x] Category labels in Khmer

## Technical requirements
- —
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/api/src/modules/analytics/**`
- `apps/mobile/lib/features/home/**`

## Risks
- —

## Completion evidence
_API part completed 2026-12-18 by backend-engineer (Claude Code). The Flutter chart is the mobile engineer's part and is not covered here._

| Criterion | Evidence | Status |
|---|---|---|
| Separate chart/series per currency; never combined | API: `byCategory` has one row per (category, currency) and per-currency `expense`/`income`; test "monthly: per-currency totals and byCategory rows with Khmer names, never combined". Chart: mobile | API MET; UI NOT VERIFIED here |
| Category labels in Khmer | API returns `nameKm`/`nameEn` per row (custom categories too); same test + runtime (`កាហ្វេ`). UI: mobile | API MET; UI NOT VERIFIED here |

Endpoint: `GET /api/v1/analytics/monthly?month=YYYY-MM` (default this month; bad month → 400). Files: `apps/api/src/modules/analytics/analytics.routes.ts`,
`src/modules/transactions/{transactions.repository.ts,transactions.service.ts}` (category names in period totals), `src/lib/dates.ts` (`monthRange`, `isMonth`), `test/analytics.test.ts`.
Checks: `pnpm check` PASS. Runtime (`wrangler dev --port 8788`): monthly 200 with Khmer category name; `month=2026-13` → 400.

## Completion evidence — mobile chart (coordinator)
| Criterion | Evidence | Status |
|---|---|---|
| Separate chart per currency, never combined | `screens_test.dart` "one chart per currency…" (chart-KHR / chart-USD; KHR rows absent from the USD chart); runtime: two charts | MET |
| Category labels in Khmer | same test (ការធ្វើដំណើរ); runtime: អាហារ, ភេសជ្ជៈ | MET |
Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
