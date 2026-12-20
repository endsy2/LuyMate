# LM-033 — Transfers between own wallets

| Field | Value |
|---|---|
| Ticket ID | LM-033 |
| Epic | EPIC 04 — Transaction Management |
| Priority | P2 |
| Size | M |
| Status | done |
| Recommended agents | database-engineer, backend-engineer, ai-engineer |
| Parallel with | — |

## Objective
Move money between wallets of the same currency; enable CREATE_TRANSFER.

## Background
CREATE_TRANSFER returns `unsupported` today.

## Scope
- `transfers` table + two linked rows
- Assistant intent support with confirmation

## Out of scope
- Currency conversion

## Dependencies
- LM-030
- LM-021

## Acceptance criteria
- [x] Transfer between different currencies → 409 unless an explicit conversion feature exists
- [x] Balances update on both wallets atomically
- [x] en-011 dataset case returns preview instead of unsupported

## Technical requirements
- D1 batch for atomicity

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/transfers/**`
- `apps/api/src/ai/**`

## Risks
- —

## Completion evidence
_Completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| Transfer between different currencies → 409 unless an explicit conversion feature exists | `test/transfers.test.ts` "different currencies → 409, nothing saved, balances unchanged"; assistant: "when "cash" is only a KHR wallet → CURRENCY_MISMATCH clarification"; runtime: USD→KHR `409 CURRENCY_MISMATCH` | MET |
| Balances update on both wallets atomically | transfer row + both legs written in one D1 batch (`transferStatements`); tests "moves money between same-currency wallets…" (both balances), "delete reverts both balances together"; runtime: ABA 10,000 → 2,500, Cash USD 0 → 7,500 | MET (atomicity by D1 batch; a mid-batch failure was not forced in a test) |
| en-011 dataset case returns preview instead of unsupported | test "en-011 returns a transfer preview; confirm moves the money once" (draft kind `transfer`, idempotent confirm, Khmer message `បានផ្ទេរ $៥០.០០ រួចរាល់។`); dataset en-011 updated; runtime same | MET |

Endpoints: `GET/POST /api/v1/transfers`, `DELETE /api/v1/transfers/:id`; assistant `CREATE_TRANSFER` → draft → `POST /assistant/confirm`.
Migration: `apps/api/migrations/0006_transfers.sql` (`transfers` table with distinct-wallet and positive-amount checks, `transactions.transfer_id`, `assistant_drafts.kind`).
Files: `src/modules/transfers/{transfers.routes.ts,transfers.service.ts}`, `src/modules/assistant/drafts.service.ts` (new: edit + confirm for all draft kinds, moved
from `transactions.service.ts`), `src/ai/tools/prepare-transaction.tool.ts` (draft kinds), `src/ai/services/{assistant.service.ts,intent.service.ts}` (`normalizeTransfer`),
`src/ai/schemas/*` (`transfer` hints in model output, `draftTransferSchema`, draft `kind/transfer/target`, `CURRENCY_MISMATCH` reason), `src/ai/prompts/{replies.ts,system.prompt.ts}`,
`src/ai/providers/mock.provider.ts`, `src/modules/transactions/*` (legs excluded from lists, edits and totals), `test/transfers.test.ts`.
Decisions: legs are expense/income rows with no category, counted in balances only; they are hidden from `/transactions` and changed only via `/transfers`;
a transfer draft cannot be edited with `PATCH /assistant/drafts` (`409 DRAFT_NOT_EDITABLE`). Model output gains an optional `transfer` object (prompt updated; Gemini not re-evaluated).
Regression proof: removing the currency check fails the 409 test; counting legs in totals fails the "not spending" test.
Checks: `pnpm check` PASS. Runtime (`wrangler dev --port 8788`): 409 mismatch → 201 → replay 200 → assistant preview → confirm → balances → daily expense unchanged.

## Completion evidence — mobile (coordinator)
Transfer drafts render as ផ្ទេរ $៥០.០០ ពី ABA ទៅ … with Confirm, no edit (test). A dedicated transfer form is not built (the assistant flow covers it). Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
