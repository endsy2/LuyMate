---
name: financial-domain
description: Apply LuyMate's money and time rules: integer minor units, USD/KHR separation, explicit conversion, Asia/Phnom_Penh days, idempotent writes and never trusting AI numbers. Use whenever code computes, stores or displays money or dates.
---

# financial-domain

## Purpose
Prevent the classic money bugs before they reach users.

## Activation criteria
Any code that parses, stores, sums, converts, formats or compares money, or groups by day/month.

## Required context
`apps/api/src/lib/money.ts`, `apps/api/src/lib/dates.ts`, `apps/mobile/lib/core/money/money.dart`, AGENTS.md Money/Time rules.

## Workflow
1. Represent amounts as integer minor units with a currency (USD cents, KHR riel). Parse decimals as strings (`toMinorUnits`), reject excess precision.
2. Sum per currency (`sumByCurrency`); never add across currencies. Conversion only when the user asks, with the rate shown and stored.
3. Store UTC ms + `local_date` (Asia/Phnom_Penh); compute periods with `periodRange`.
4. Writes from the assistant go through a draft + explicit confirm; make them idempotent (deterministic ids / unique keys).
5. Amounts from AI are re-derived from the user's words; on disagreement or missing data, ask for clarification.
6. Add tests for boundaries: 0.01 USD, large KHR, 3-decimal input, midnight Phnom Penh, month edges.

## Project constraints
No floats, no implicit FX, no default currency guess, no AI-computed totals.

## Verification
`pnpm --filter @luymate/api test`; `flutter test test/money_test.dart`.

## Deliverables
Code that follows the rules plus boundary tests.
