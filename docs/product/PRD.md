# LuyMate — MVP product requirements

## Problem
Cambodians juggle US dollars and riel, cash and several bank wallets. Expense apps are English-first, assume one
currency and make entry slow. Typing Khmer on a phone is tedious, so people stop tracking.

## Vision
"Tell LuyMate what you spent, in Khmer, and it remembers." A Khmer-first assistant that turns a spoken or typed
sentence into correct, confirmed records in the right currency, and answers questions about spending out loud.

## Target users
1. **Young urban earners (primary)** — 20–35, Android, paid in USD, spend in both currencies, comfortable with voice notes.
2. **Small family managers** — track household cash in riel, prefer speaking Khmer.

## MVP goals and success metrics
| Goal | Metric (pilot, fictional/consenting testers) |
|---|---|
| Fast entry | Voice command → saved transaction in < 15 s median |
| Correct money | 0 saved transactions with wrong currency or amount after user confirmation; ≥ 90% of previews need no edit |
| Khmer understanding | ≥ 85% intent accuracy and ≥ 85% amount accuracy on the Khmer evaluation set (real model) |
| Low cost | ≤ 20 AI calls per active user per day; mock in all automated testing |
| Retention signal | Testers log on ≥ 4 of 7 days in the pilot week |

## Milestone 1 — vertical slice (product validation)
1. Record a Khmer voice command. 2. Send audio to the API. 3. Extract expenses with Gemini. 4. Show a transaction
preview. 5. Confirm. 6. Save to D1. 7. Show updated daily spending. 8. Play a Khmer spoken confirmation.

## MVP scope (P0/P1)
- Account: anonymous device registration with JWT; profile language (Khmer default).
- Wallets: USD and KHR wallets with balances; defaults created on registration.
- Transactions: assistant (text/voice/receipt) and manual entry; history; categories (system + custom).
- Assistant: intents in `docs/ai/architecture.md`; previews, clarifications, confirmations; Khmer TTS replies.
- Dashboard: today's and this month's spending per currency; category breakdown chart.
- Budgets: monthly category budgets per currency; status by voice ("how is my food budget?").
- Receipts: photo → draft expense (no storage by default).
- Security/privacy: per-user isolation, data export and deletion, limits, no sensitive logging.

## Later (P2)
Savings goals, transfers, update/delete by voice, offline outbox sync, production auth (phone OTP / Google),
notifications, currency conversion with user-entered rates, iOS release.

## Non-goals (MVP)
Bank account linking, investment advice, multi-user households, web app, real payment processing.

## Constraints
Free-tier Cloudflare, Flash-Lite models, Android first, no real financial data during the prototype, AI never
writes without confirmation, USD and KHR never mixed without explicit conversion.

## Risks
| Risk | Mitigation |
|---|---|
| Khmer speech accuracy on real recordings | Early evaluation (LM-052, LM-062); always show preview; easy edit |
| AI cost growth | Limits, mock default, Flash-Lite, deterministic replies |
| Wrong amounts erode trust | Backend parsing, clarification over guessing, confirmation step |
| Khmer TTS quality | Text always shown; voice optional; native-speaker review (LM-072) |
