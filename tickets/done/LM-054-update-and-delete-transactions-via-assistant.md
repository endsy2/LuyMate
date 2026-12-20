# LM-054 — Update and delete transactions via assistant

| Field | Value |
|---|---|
| Ticket ID | LM-054 |
| Epic | EPIC 06 — AI Assistant and Intent Recognition |
| Priority | P2 |
| Size | M |
| Status | done |
| Recommended agents | ai-engineer, backend-engineer |
| Parallel with | — |

## Objective
'Delete my last transaction' works with confirmation.

## Background
Intents return unsupported today.

## Scope
- Draft-based update/delete with preview + confirm

## Out of scope
- Bulk edits

## Dependencies
- LM-030
- LM-050

## Acceptance criteria
- [x] Delete requires confirm and only affects the caller's transaction
- [x] en-010 returns preview

## Technical requirements
- —
- Khmer: Reply/message text has km and en variants; Khmer amounts use Khmer digits.

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/ai/**`

## Risks
- —

## Completion evidence
_API part completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| Delete requires confirm and only affects the caller's transaction | `test/assistant-changes.test.ts` "en-010 previews the latest transaction; nothing changes until confirm; confirm is idempotent", "only the caller's transactions…" (bob confirming → 404, bob's row untouched), "edited after the preview → 409 EDIT_CONFLICT; deleted meanwhile → 404", "transfer legs are never the target" | MET |
| en-010 returns preview | same first test (draft kind `delete`, Khmer preview); dataset en-010 status → `preview`; runtime: preview → confirm → replay → daily back to 0 | MET |
| (brief) Update via draft → preview → confirm | tests "previews before/after; confirm changes only the amount…", "a named category changes too", "a different currency → CURRENCY_MISMATCH; no currency → MISSING_CURRENCY" | MET |

Files: `src/ai/services/{assistant.service.ts,intent.service.ts}` (`normalizeUpdate`), `src/ai/tools/prepare-transaction.tool.ts` (`prepareChangeTool`),
`src/modules/assistant/drafts.service.ts` (`confirmChange`: draft confirmation and row change in one batch, both guarded by "row unchanged since preview"),
`src/ai/prompts/{replies.ts,system.prompt.ts}`, `src/ai/evaluation/fixtures/dataset.json`, `test/assistant-changes.test.ts`. No migration (uses `assistant_drafts.kind` from 0006).
Decisions: only "my last transaction" is supported (newest non-deleted, non-transfer row); update changes amount (same currency, re-derived from the user's words),
plus category/date only when the model names them; the note is never changed; the existing `/assistant/confirm` idempotency is reused.
Regression proof: removing the `updated_at` guard fails the EDIT_CONFLICT test.
Checks: `pnpm check` PASS (256 tests). Runtime (`wrangler dev --port 8788`, mock AI): delete preview → confirm → replay → daily 0. Update was tested with a mock
handler only (no dataset fixture for UPDATE_TRANSACTION). UI: NOT VERIFIED here (mobile).

## Completion evidence — mobile (coordinator)
Preview card renders update (កែ៖ before → after) and delete (លុប៖ item) drafts, no edit button; 409 EDIT_CONFLICT keeps the draft pending with a message.
Tests: assistant_screen_test "LM-033/054…" group. Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
