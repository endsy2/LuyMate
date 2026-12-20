---
name: ai-evaluation
description: Measure LuyMate's AI understanding against the fictional Khmer/English/mixed dataset: mock contract tests always, real Gemini evaluation only when explicitly approved. Use after prompt/model changes or to record a baseline.
---

# ai-evaluation

## Purpose
Know whether a change made Khmer understanding better or worse.

## Activation criteria
Prompt, schema, model or parser changes; new dataset cases; establishing a baseline (ticket LM-052).

## Required context
`docs/ai/evaluation.md`, `apps/api/src/ai/evaluation/fixtures/dataset.json`.

## Workflow
1. Add/adjust fictional cases in `dataset.json` (id, language, input, expected). Never use real user data.
2. Run mock contract tests: `pnpm --filter @luymate/api test` (validates parser/normalizer against expectations).
3. Real run (needs user approval for paid calls and a key in the shell env, not in files): `RUN_GEMINI_EVAL=1 GEMINI_API_KEY=… pnpm --filter @luymate/api eval:gemini`.
4. Read `apps/api/eval-results/latest.json` (git-ignored); record accuracy per language/tag and failures in `docs/ai/evaluation.md`.
5. Turn systematic failures into prompt/parser changes or tickets.

## Project constraints
Never run the real evaluation in CI or without approval; do not commit raw model outputs.

## Verification
Mock tests PASS; real-run metrics recorded with date, model ID and case count.

## Deliverables
Updated dataset, evaluation results summary, follow-up tickets.
