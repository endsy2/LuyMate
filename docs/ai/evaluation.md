# AI evaluation

## Dataset
`apps/api/src/ai/evaluation/fixtures/dataset.json` — 40 fictional cases: 19 Khmer, 13 English, 8 mixed. Tags cover
Khmer digits, Khmer number words (ម៉ឺន, សែន, លាន, កន្លះ), cents, thousands separators, multiple transactions, mixed
currencies, relative dates, missing amount, missing currency, ambiguous amount, queries, delete (en-010, `preview`),
transfer (en-011, `preview`, with `transfer` wallet hints), budget status (en-012, `answer`, category `food`) and
prompt injection. Each case lists the expected intent, status, and per-transaction `amountText`, minor-unit amount,
currency, category and day offset.

## Two separate suites
| Suite | What it proves | When |
|---|---|---|
| `evaluation.test.ts` (mock contract) | Given an ideal model output, the backend produces exactly the expected amounts, currencies, dates and clarifications. Tests our parser/normalizer, not the model. | Every `pnpm test`, CI |
| `gemini.eval.test.ts` (real) | How often the real model gets intent and amounts right. | Manually, with approval: `RUN_GEMINI_EVAL=1 GEMINI_API_KEY=… pnpm --filter @luymate/api eval:gemini` |

The real suite is excluded from the default Vitest config and skips itself unless both variables are set. It writes
`apps/api/eval-results/latest.json` (git-ignored). Cost: 40 short requests per run.

## Metrics
- Intent accuracy (exact match).
- Amount accuracy on create intents (set of `amountMinor currency` equals expected; for clarification cases, any
  clarification counts as correct).
- Later: per-tag accuracy, voice-recording accuracy (LM-062), latency, tokens.

## Results log
| Date | Model | Cases | Intent acc. | Amount acc. | Notes |
|---|---|---|---|---|---|
| — | — | — | — | — | No real run yet (needs approval; LM-052). |
