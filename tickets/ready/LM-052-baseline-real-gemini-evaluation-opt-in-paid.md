# LM-052 — Baseline real Gemini evaluation (opt-in, paid)

| Field | Value |
|---|---|
| Ticket ID | LM-052 |
| Epic | EPIC 06 — AI Assistant and Intent Recognition |
| Priority | P0 |
| Size | S |
| Status | ready |
| Recommended agents | ai-engineer |
| Parallel with | All mobile tickets |

## Objective
Measure real intent/amount accuracy and validate the Gemini schema/TTS assumptions.

## Background
All AI behaviour is mock-verified only (KI-05, KI-06).

## Scope
- Run `eval:gemini` once with a user-provided key (user approves cost)
- One manual TTS call to confirm output MIME/quality
- Verify and fill `pricing.ts`
- Fix schema/prompt issues found

## Out of scope
- Voice recordings (LM-062)

## Dependencies
- None

## Acceptance criteria
- [ ] Results table in docs/ai/evaluation.md with date, model, intent and amount accuracy
- [ ] Any schema rejection fixed and covered by a mock test
- [ ] Pricing entries verified with source date or left null with reason
- [ ] No key or raw outputs committed

## Technical requirements
- Key only in shell env

## Testing requirements
- `RUN_GEMINI_EVAL=1 GEMINI_API_KEY=… pnpm --filter @luymate/api eval:gemini`
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `docs/ai/evaluation.md`
- `apps/api/src/ai/config/pricing.ts`
- `apps/api/src/ai/prompts/**`

## Risks
- Paid calls require explicit approval (blocking)

## Completion evidence
_Not started._
