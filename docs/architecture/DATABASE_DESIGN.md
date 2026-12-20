# Database design (D1 / SQLite via Drizzle)

Source of truth: `apps/api/src/db/schema.ts`; migrations in `apps/api/migrations/`.

## Conventions
- Money: `amount_minor INTEGER` + `currency TEXT ('USD'|'KHR')`; `CHECK (amount_minor > 0)` on transactions.
- Time: `*_at INTEGER` = UTC epoch ms; `local_date TEXT` = `YYYY-MM-DD` in Asia/Phnom_Penh.
- IDs: text with prefix (`drf_…`, `cat_…`, `wal_…`, `tx_…` for manual transactions); transactions from drafts use `<draftId>_<index>`.
- Every user-owned row has `user_id` and an index starting with `user_id`.
- Soft delete via `deleted_at` for transactions and transfers.

## Current tables (migrations 0000–0009)
| Table | Purpose | Key columns / constraints |
|---|---|---|
| `users` | Account | `id` PK, `locale` (`km` default) |
| `wallets` | Money containers, one currency each | `user_id` FK, `currency`, `opening_balance_minor`, `archived_at`; idx `user_id` |
| `categories` | System (`user_id` NULL) + custom | unique (`user_id`, `key`); 15 system rows seeded by 0001 |
| `transactions` | Income/expense records | `user_id`, `wallet_id`, `category_id`, `type`, `amount_minor` CHECK > 0, `currency`, `occurred_at`, `local_date`, `source`, `draft_id`, `client_id`, `transfer_id` (0006), `updated_at`, `deleted_at`; idx (`user_id`, `local_date`), idx (`user_id`, `occurred_at`), idx `draft_id`, idx `transfer_id`, unique (`user_id`, `client_id`) (migration 0003, LM-030). Transfer legs (`transfer_id` set, no category) count in balances only, never in totals/budgets/lists |
| `assistant_drafts` | AI-prepared changes awaiting confirmation | `kind` transactions/transfer/update/delete (0006), `payload` (validated JSON; a bare array for `transactions`), `status` pending/confirmed, `expires_at`, `version` (0010; +1 per edit, a confirm only applies to the version it read) |
| `assistant_contexts` | Pending clarification per user (LM-053, 0004) | `user_id` PK, `payload` (validated fields only: decimal amount, currency, category, day; no text), `expires_at` (10 min) |
| `budgets` | Monthly limit per category + currency (LM-090, 0005) | `category_id` FK, `currency`, `month` `YYYY-MM`, `limit_minor` CHECK > 0; unique (`user_id`,`category_id`,`currency`,`month`); spent computed, never stored |
| `transfers` | Money moved between own same-currency wallets (LM-033, 0006) | `from_wallet_id`, `to_wallet_id` (CHECK different), `amount_minor` CHECK > 0, `currency`, `client_id` unique per user, `draft_id`, `deleted_at`; two legs in `transactions` via `transactions.transfer_id` |
| `savings_goals` | Savings goals (LM-100, 0007) | `currency`, `target_minor` CHECK > 0, `target_date`; progress = Σ contributions (no stored counter) |
| `savings_contributions` | Allocations to a goal (0007) | `goal_id`, `wallet_id` (same currency as goal), `amount_minor` CHECK > 0, `client_id` unique per user; does not change wallet balances (prototype) |
| `receipts` | Consented receipt images in R2 (LM-111, 0008) | `r2_key` `receipts/<userId>/<id>`, `mime`, `size_bytes`, `draft_id`, `consent_at`, `retention_until` (idx; daily purge) |
| `rate_limits` | Burst counters (LM-131, 0009) | PK (`key`, `window_start`); key `u:<userId>` or `ip:<HMAC>`; rows older than 1 h purged daily |
| `devices` | One row per app install (LM-010) | `user_id` FK, `device_id_hash` (SHA-256 of client UUID) unique, `created_ip_hash` (HMAC, throttling only), `last_seen_at` |
| `refresh_tokens` | Rotating refresh tokens (LM-010) | `token_hash` (SHA-256) unique, `family_id`, `expires_at`, `revoked_at`, `replaced_by_id`; idx `family_id`, (`device_id`,`created_at`) |
| `ai_usage` | AI metering (metadata only) | `kind`, `model`, tokens, `audio_ms`, `latency_ms`, `success`, `error_code`, `est_cost_micro_usd`, `local_date`; idx (`user_id`,`local_date`,`kind`), (`local_date`,`kind`) |

Balance = `opening_balance_minor + Σ income − Σ expense` (non-deleted, including transfer legs), computed in SQL per wallet.

Account deletion (LM-132): R2 receipt objects first, then all user rows in one D1 batch (children before parents);
`ai_usage.user_id` is set to `deleted` instead of deleting (app-wide daily quota).

## Planned changes (by ticket)
None pending from the current backlog. (LM-100 deviates from the earlier plan: no `saved_minor` column; progress is summed.)

## Integrity rules
- Never mix currencies in one row or one SUM; group by `currency`.
- A transaction's currency must equal its wallet's currency (checked at confirm; enforce on manual create too).
- Applied migrations are never edited.
