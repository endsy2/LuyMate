---
name: gemini-integration
description: Change LuyMate's Gemini usage safely: prompts, structured-output schema, tools, provider adapter, TTS, limits and model configuration, with mock-first tests. Use for any change under apps/api/src/ai.
---

# gemini-integration

## Purpose
Improve AI behaviour while keeping it validated, cheap and provider-independent.

## Activation criteria
Prompt/schema/intent/tool changes, provider or model changes, TTS or voice handling, cost-limit changes.

## Required context
`docs/ai/architecture.md`, `docs/ai/prompts.md`, `docs/ai/model-configuration.md`, `src/ai/**`.

## Workflow
1. Change the Zod schema first (`src/ai/schemas`); the JSON schema sent to Gemini derives from it.
2. Update prompts in `src/ai/prompts` (untrusted data stays inside delimiters; no numbers produced by the model for users).
3. Business decisions stay in backend code (`normalizeTransactions`, tools); add a tool only by registering it in `src/ai/tools/registry.ts` with Zod params.
4. Add mock tests (`MockProvider` handlers) for the new behaviour and its failure modes; add dataset cases if relevant.
5. Real model check only with explicit user approval: `RUN_GEMINI_EVAL=1 GEMINI_API_KEY=… pnpm --filter @luymate/api eval:gemini`.
6. Update `docs/ai/*`.

## Project constraints
Model IDs via env only; never substitute a paid model; never log prompts/transcripts/audio/amounts; verify SDK fields against `node_modules/@google/genai/dist/genai.d.ts` and official docs.

## Verification
`pnpm --filter @luymate/api test` (includes dataset contract test).

## Deliverables
Code + tests + docs; evaluation numbers if a real run was approved.
