# LM-091 — Budget status in the assistant

| Field | Value |
|---|---|
| Ticket ID | LM-091 |
| Epic | EPIC 10 — Budget Management |
| Priority | P1 |
| Size | S |
| Status | done |
| Recommended agents | ai-engineer |
| Parallel with | — |

## Objective
'How am I doing on my food budget?' answers with real data.

## Background
GET_BUDGET_STATUS is unsupported today.

## Scope
- Register `get_budget_status` tool
- Khmer/English templates

## Out of scope
- —

## Dependencies
- LM-090

## Acceptance criteria
- [x] en-012 returns answer with spent/limit per currency
- [x] No budget → helpful message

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
_Completed 2026-12-18 by backend-engineer (Claude Code)._

| Criterion | Evidence | Status |
|---|---|---|
| en-012 returns answer with spent/limit per currency | `test/budgets.test.ts` "en-012 answers with spent/limit per currency (km with Khmer digits, en)" (one line per currency, over-budget shown); runtime: `ថវិកាខែនេះ៖ • អាហារ: ចាយ ៤៥,០០០ ៛ នៃ ១០០,០០០ ៛ (នៅសល់ ៥៥,០០០ ៛)` | MET |
| No budget → helpful message | test "no budget → helpful message; another user's budget is never used" (km and en) | MET |

Files: `src/ai/tools/get-budget-status.tool.ts` (registered as `get_budget_status` in `src/ai/tools/registry.ts`), `src/ai/services/assistant.service.ts`,
`src/ai/prompts/replies.ts` (`budgetStatusText`, km/en), `src/ai/evaluation/fixtures/dataset.json` (en-012: status `answer`, query.categoryKey `food`).
Amounts come from SQL via `listBudgets`; the model only picks the intent and category.
Regression proof: ignoring the category filter in the tool fails the en-012 test.
Checks: `pnpm check` PASS. Runtime (`wrangler dev --port 8788`, mock AI): see first row.

Coordinator: verified `pnpm check` PASS (273 tests, 19 files) on 2026-12-18 after the backend run; moved to done.
