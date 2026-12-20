# LM-003 — Provider-independent AI layer (chat, voice, TTS, confirm, receipt)

| Field | Value |
|---|---|
| Ticket ID | LM-003 |
| Epic | EPIC 01 — Project Foundation |
| Priority | P0 |
| Size | L |
| Status | done |
| Recommended agents | ai-engineer, backend-engineer, security-reviewer |
| Parallel with | — |

## Objective
Khmer-first AI infrastructure with Gemini + mock providers, safety rules, cost controls and tests.

## Background
Requested on 2026-12-18. See docs/ai/architecture.md.

## Scope
- Assistant endpoints chat/voice/tts/confirm/receipt
- Zod model schema, prompts, tool registry
- Khmer money parser, speech normalisation, WAV handling
- Drafts + idempotent confirm
- Daily limits + usage tracking + pricing table
- 40-case dataset, mock contract tests, opt-in real eval

## Out of scope
- Real Gemini baseline (LM-052)
- Clarification turns (LM-053)

## Dependencies
- LM-001

## Acceptance criteria
- [x] All 15 required test scenarios pass with the mock provider
- [x] No real Gemini calls in `pnpm test`
- [x] docs/ai/* written

## Technical requirements
- docs/ai/*.md

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/ai/**`
- `apps/api/src/modules/**`
- `apps/api/test/**`
- `docs/ai/**`

## Risks
- Real model behaviour unverified (KI-05)

## Completion evidence
- PASS `pnpm --filter @luymate/api test` (117 tests incl. 40 dataset cases and review regressions)
- PASS independent reviewer pass (6 medium + 3 low findings, all fixed with tests; see docs/HANDOFF.md → Review)
- PASS runtime vertical slice via curl on `wrangler dev` (mock): chat preview → confirm → replayed confirm → Khmer monthly total 12,000 ៛
- NOT VERIFIED: real Gemini understanding/TTS (needs approved paid run, LM-052)
