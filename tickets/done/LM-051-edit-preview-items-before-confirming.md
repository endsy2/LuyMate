# LM-051 — Edit preview items before confirming

| Field | Value |
|---|---|
| Ticket ID | LM-051 |
| Epic | EPIC 06 — AI Assistant and Intent Recognition |
| Priority | P1 |
| Size | M |
| Status | done |
| Recommended agents | backend-engineer, flutter-engineer |
| Parallel with | — |

## Objective
Users can correct amount, category, wallet or date before saving.

## Background
Reduces wrong saves.

## Scope
- `PATCH /api/v1/assistant/drafts/:id` (validated, user-scoped)
- Edit sheet in preview card

## Out of scope
- —

## Dependencies
- LM-050

## Acceptance criteria
- [x] Edited amount is validated as minor units; currency must match wallet
- [x] Confirmed drafts cannot be edited (409)
- [x] Another user's draft → 404

## Technical requirements
- Reuse draftTransactionSchema
- Khmer: All new strings in `app_km.arb` and `app_en.arb`; Khmer default; amounts with Khmer digits in km.

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/api/src/modules/assistant/**`
- `apps/mobile/lib/features/assistant/**`

## Risks
- —

## Completion evidence
_API part completed 2026-12-18 by backend-engineer (Claude Code). The edit sheet (UI) is the mobile engineer's part._

| Criterion | Evidence | Status |
|---|---|---|
| Edited amount is validated as minor units; currency must match wallet | `test/drafts.test.ts` "amount must be positive integer minor units within the ceiling" (0, −1, 1.5, "15000" → 400; ceiling → `AMOUNT_TOO_LARGE`), "currency must match the wallet…" (`409 CURRENCY_MISMATCH`, bob's/archived wallet → 404), "category kind, future date, bad date and empty list → 400"; runtime: USD item on KHR wallet → 409 | MET (API) |
| Confirmed drafts cannot be edited (409) | test "confirmed → 409, expired → 410, another user's → 404" (`DRAFT_ALREADY_CONFIRMED`); runtime 409 | MET |
| Another user's draft → 404 | same test (`DRAFT_NOT_FOUND`); runtime 404 | MET |
| (brief) Returns the updated draft plus a fresh km/en preview; confirm saves edited items | tests "replaces items, marks changed amounts as user-edited, returns a Khmer preview, saves nothing", "confirm saves the edited items" | MET |

Endpoint: `PATCH /api/v1/assistant/drafts/:id` `{ transactions, locale }` → `{ id, expiresAt, transactions, message }`.
Files: `apps/api/src/modules/assistant/assistant.routes.ts`, `src/modules/transactions/transactions.service.ts` (`editDraft`, reuses `checkFields` from
`manual-transactions.service.ts`), `src/ai/schemas/transaction.schema.ts` (`amountSource` gains `"user"`), `test/drafts.test.ts`. No migration.
Decisions: `amountSource` is set by the server (`"user"` when amount/currency changed vs the item at the same index); editing restarts the 15-minute expiry;
items may use system or the caller's custom category keys (resolved per user at confirm, since LM-033 relaxed `draftTransactionSchema.categoryKey`).
Regression proof: removing the per-item checks fails 3 tests.
Checks: `pnpm check` PASS. Runtime (`wrangler dev --port 8788`): edit 200 (km and en preview) → USD on KHR wallet 409 → confirm saves 6,000 ៛ → edit again 409 → other user 404.

## Completion evidence — mobile edit sheet (coordinator)
Edit sheet in the preview card: amount (Khmer digits accepted, integer minor units), category of the same kind, note.
Tests: `apps/mobile/test/features/assistant/assistant_screen_test.dart` LM-051 group (15,000 sent as 15000; invalid amount rejected);
edit-vs-confirm race fixed (`DraftStatus.editing`, `review_fixes_test.dart`). Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
