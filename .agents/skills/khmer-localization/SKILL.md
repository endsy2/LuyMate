---
name: khmer-localization
description: Add or review Khmer/English localization in LuyMate: ARB strings, API reply templates, Khmer digits and number words, typography and mixed-language input. Use when adding user-facing text or handling Khmer parsing.
---

# khmer-localization

## Purpose
Make Khmer the natural default and keep both languages complete.

## Activation criteria
New UI text, API reply text, Khmer parsing/pronunciation issues, Khmer layout bugs.

## Required context
`docs/ai/khmer-language.md`, `apps/mobile/lib/l10n/*.arb`, `apps/api/src/ai/prompts/replies.ts`, `apps/api/src/lib/khmer-number.ts`.

## Workflow
1. Add the key to `app_km.arb` and `app_en.arb` (with `@key` description for context); run `flutter gen-l10n`.
2. API replies: add both `km` and `en` variants in `replies.ts`; amounts via `formatMoney` (+ `arabicToKhmerDigits` for km).
3. Parsing: extend `khmer-number.ts` lexicon with tests in `test/lib.test.ts`; add dataset cases for new expressions.
4. Speech: amounts pass through `normalizeForSpeech`; add a test for new patterns.
5. Typography: Noto Sans Khmer, line height ≥ 1.5, no clipping in tight widgets.

## Project constraints
Prefer plain, everyday Khmer; avoid machine-translated phrasing; flag strings needing native-speaker review in the ticket.

## Verification
`pnpm --filter @luymate/api test`; `cd apps/mobile && flutter test`; visual check with long Khmer strings.

## Deliverables
Updated ARB/templates/parsers with tests; list of strings needing native review.
