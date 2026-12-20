# LM-083 — Spending comparison view

| Field | Value |
|---|---|
| Ticket ID | LM-083 |
| Epic | EPIC 09 — Dashboard and Analytics |
| Priority | P2 |
| Size | M |
| Status | done |
| Recommended agents | backend-engineer, flutter-engineer |
| Parallel with | — |

## Objective
Compare periods (this vs last month).

## Background
Assistant already answers comparisons.

## Scope
- /analytics/compare + UI

## Out of scope
- —

## Dependencies
- LM-082

## Acceptance criteria
- [x] Differences computed per currency in backend

## Technical requirements
- —
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/api/src/modules/analytics/**`

## Risks
- —

## Completion evidence
_API part completed 2026-12-18 by backend-engineer (Claude Code). The comparison view is the mobile engineer's part._

| Criterion | Evidence | Status |
|---|---|---|
| Differences computed per currency in backend | `difference = current − comparison` per currency; test "compare: this month vs last month with per-currency differences" (KHR −10,000, USD +100); runtime | MET (API) |

Endpoint: `GET /api/v1/analytics/compare?period=&compareTo=` (defaults this_month vs last_month; `COMPARE_DEFAULT` moved to `src/lib/dates.ts` and shared with the assistant).
Files: `apps/api/src/modules/analytics/analytics.routes.ts`, `src/lib/dates.ts`, `src/ai/services/assistant.service.ts` (import only), `test/analytics.test.ts`.
Regression proof: turning the subtraction into an addition fails the compare test.
Checks: `pnpm check` PASS. Runtime (`wrangler dev --port 8788`): compare 200 with per-currency difference. UI: NOT VERIFIED here (mobile).

## Completion evidence — mobile view (coordinator)
Comparison card per currency (this month, last month, server-computed difference). Test in `screens_test.dart` (-១០,០០០ ៛); runtime: +២៥,០០០ ៛ / +$២.០០. Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
