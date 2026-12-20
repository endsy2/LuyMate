# LM-072 — Voice settings and Khmer pronunciation review

| Field | Value |
|---|---|
| Ticket ID | LM-072 |
| Epic | EPIC 08 — Khmer Text-to-Speech |
| Priority | P2 |
| Size | S |
| Status | backlog |
| Recommended agents | ui-ux-designer, ai-engineer |
| Parallel with | — |

## Objective
Pick a voice and validate Khmer pronunciation with native speakers.

## Background
—

## Scope
- Voice choice
- Native review of templates/numbers

## Out of scope
- —

## Dependencies
- LM-071
- LM-052

## Acceptance criteria
- [ ] Review notes recorded; issues turned into template/normalizer fixes with tests

## Technical requirements
- —
- Khmer: Core of this ticket.

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/ai/prompts/replies.ts`
- `docs/ai/khmer-language.md`

## Risks
- —

## Completion evidence
_Not started._
