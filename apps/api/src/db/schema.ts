import { sql } from 'drizzle-orm';
import {
  check,
  index,
  integer,
  primaryKey,
  sqliteTable,
  text,
  uniqueIndex,
} from 'drizzle-orm/sqlite-core';

/**
 * Money: integer minor units (USD cents, KHR riel) + explicit currency.
 * Time: `*_at` columns are UTC epoch ms; `local_date` is the Asia/Phnom_Penh day.
 */
const currency = () => text({ enum: ['USD', 'KHR'] }).notNull();
const createdAt = () =>
  integer('created_at')
    .notNull()
    .default(sql`(unixepoch('subsec') * 1000)`);

export const users = sqliteTable('users', {
  id: text().primaryKey(),
  displayName: text('display_name'),
  locale: text({ enum: ['km', 'en'] })
    .notNull()
    .default('km'),
  createdAt: createdAt(),
});

export const wallets = sqliteTable(
  'wallets',
  {
    id: text().primaryKey(),
    userId: text('user_id')
      .notNull()
      .references(() => users.id),
    name: text().notNull(),
    currency: currency(),
    openingBalanceMinor: integer('opening_balance_minor').notNull().default(0),
    archivedAt: integer('archived_at'),
    createdAt: createdAt(),
  },
  (t) => [index('wallets_user_idx').on(t.userId)],
);

export const categories = sqliteTable(
  'categories',
  {
    id: text().primaryKey(),
    /** NULL = built-in system category. */
    userId: text('user_id').references(() => users.id),
    key: text().notNull(),
    kind: text({ enum: ['expense', 'income'] }).notNull(),
    nameKm: text('name_km').notNull(),
    nameEn: text('name_en').notNull(),
    createdAt: createdAt(),
  },
  (t) => [uniqueIndex('categories_user_key_idx').on(t.userId, t.key)],
);

export const transactions = sqliteTable(
  'transactions',
  {
    id: text().primaryKey(),
    userId: text('user_id')
      .notNull()
      .references(() => users.id),
    walletId: text('wallet_id')
      .notNull()
      .references(() => wallets.id),
    categoryId: text('category_id').references(() => categories.id),
    type: text({ enum: ['expense', 'income'] }).notNull(),
    amountMinor: integer('amount_minor').notNull(),
    currency: currency(),
    note: text(),
    occurredAt: integer('occurred_at').notNull(),
    localDate: text('local_date').notNull(),
    source: text({ enum: ['manual', 'assistant', 'voice', 'receipt'] }).notNull(),
    /** Set when created by confirming an assistant draft (idempotency anchor). */
    draftId: text('draft_id').references(() => assistantDrafts.id),
    /** Client-generated UUID for manual creates: unique per user, makes POST idempotent. */
    clientId: text('client_id'),
    /**
     * Set on the two legs of a transfer between own wallets (LM-033): expense leg on the source,
     * income leg on the destination. Legs count in balances but never in spending/income totals.
     */
    transferId: text('transfer_id').references(() => transfers.id),
    deletedAt: integer('deleted_at'),
    updatedAt: integer('updated_at'),
    createdAt: createdAt(),
  },
  (t) => [
    index('transactions_user_date_idx').on(t.userId, t.localDate),
    index('transactions_user_occurred_idx').on(t.userId, t.occurredAt),
    index('transactions_draft_idx').on(t.draftId),
    index('transactions_transfer_idx').on(t.transferId),
    uniqueIndex('transactions_user_client_idx').on(t.userId, t.clientId),
    check('transactions_amount_positive', sql`${t.amountMinor} > 0`),
  ],
);

/** Pending AI-prepared mutations awaiting explicit user confirmation. */
export const assistantDrafts = sqliteTable(
  'assistant_drafts',
  {
    id: text().primaryKey(),
    userId: text('user_id')
      .notNull()
      .references(() => users.id),
    /** JSON of validated, normalized draft transactions. Never raw model output. */
    payload: text().notNull(),
    source: text({ enum: ['assistant', 'voice', 'receipt'] }).notNull(),
    /** What confirming does: create transactions, create a transfer, or edit/delete one transaction. */
    kind: text({ enum: ['transactions', 'transfer', 'update', 'delete'] })
      .notNull()
      .default('transactions'),
    status: text({ enum: ['pending', 'confirmed'] })
      .notNull()
      .default('pending'),
    expiresAt: integer('expires_at').notNull(),
    confirmedAt: integer('confirmed_at'),
    /** Bumped on every edit; a confirm applies only the version it read (LM-130). */
    version: integer().notNull().default(0),
    createdAt: createdAt(),
  },
  (t) => [index('assistant_drafts_user_idx').on(t.userId)],
);

/** AI usage metadata for limits and cost tracking. Never stores prompts, audio or replies. */
export const aiUsage = sqliteTable(
  'ai_usage',
  {
    id: integer().primaryKey({ autoIncrement: true }),
    userId: text('user_id').notNull(),
    kind: text({ enum: ['llm', 'tts'] }).notNull(),
    requestType: text('request_type').notNull(),
    model: text().notNull(),
    inputTokens: integer('input_tokens'),
    outputTokens: integer('output_tokens'),
    audioMs: integer('audio_ms'),
    latencyMs: integer('latency_ms').notNull(),
    success: integer({ mode: 'boolean' }).notNull(),
    errorCode: text('error_code'),
    /** Estimated cost in micro-USD; NULL when the price is not configured. */
    estCostMicroUsd: integer('est_cost_micro_usd'),
    localDate: text('local_date').notNull(),
    createdAt: createdAt(),
  },
  (t) => [
    index('ai_usage_user_day_idx').on(t.userId, t.localDate, t.kind),
    index('ai_usage_day_idx').on(t.localDate, t.kind),
  ],
);

/** One row per app install. The raw client deviceId is never stored, only its SHA-256. */
export const devices = sqliteTable(
  'devices',
  {
    id: text().primaryKey(),
    userId: text('user_id')
      .notNull()
      .references(() => users.id),
    deviceIdHash: text('device_id_hash').notNull(),
    /** HMAC of the registering IP (not reversible without JWT_SECRET); used only for throttling. */
    createdIpHash: text('created_ip_hash').notNull(),
    lastSeenAt: integer('last_seen_at').notNull(),
    createdAt: createdAt(),
  },
  (t) => [
    uniqueIndex('devices_device_id_hash_idx').on(t.deviceIdHash),
    index('devices_ip_created_idx').on(t.createdIpHash, t.createdAt),
  ],
);

/**
 * Rotating refresh tokens. Only the SHA-256 of the token is stored. Each refresh revokes the
 * presented token and issues a new one in the same family; presenting a revoked token is treated
 * as theft and revokes the whole family.
 */
export const refreshTokens = sqliteTable(
  'refresh_tokens',
  {
    id: text().primaryKey(),
    userId: text('user_id')
      .notNull()
      .references(() => users.id),
    deviceId: text('device_id')
      .notNull()
      .references(() => devices.id),
    familyId: text('family_id').notNull(),
    tokenHash: text('token_hash').notNull(),
    expiresAt: integer('expires_at').notNull(),
    revokedAt: integer('revoked_at'),
    replacedById: text('replaced_by_id'),
    createdAt: createdAt(),
  },
  (t) => [
    uniqueIndex('refresh_tokens_hash_idx').on(t.tokenHash),
    index('refresh_tokens_family_idx').on(t.familyId),
    index('refresh_tokens_device_created_idx').on(t.deviceId, t.createdAt),
  ],
);

/**
 * One pending clarification per user (LM-053): validated partial items + the missing reasons,
 * so a short reply ("រៀល", "5000") can complete the request. Never stores raw text or transcripts.
 */
export const assistantContexts = sqliteTable('assistant_contexts', {
  userId: text('user_id')
    .primaryKey()
    .references(() => users.id),
  /** JSON validated by `pendingContextSchema` (ai/services/follow-up.service.ts). */
  payload: text().notNull(),
  expiresAt: integer('expires_at').notNull(),
  createdAt: createdAt(),
});

/** Monthly spending limit per category and currency (LM-090). Spent is always computed, never stored. */
export const budgets = sqliteTable(
  'budgets',
  {
    id: text().primaryKey(),
    userId: text('user_id')
      .notNull()
      .references(() => users.id),
    categoryId: text('category_id')
      .notNull()
      .references(() => categories.id),
    currency: currency(),
    /** YYYY-MM (Asia/Phnom_Penh calendar month). */
    month: text().notNull(),
    limitMinor: integer('limit_minor').notNull(),
    updatedAt: integer('updated_at'),
    createdAt: createdAt(),
  },
  (t) => [
    uniqueIndex('budgets_user_cat_cur_month_idx').on(t.userId, t.categoryId, t.currency, t.month),
    index('budgets_user_month_idx').on(t.userId, t.month),
    check('budgets_limit_positive', sql`${t.limitMinor} > 0`),
  ],
);

/** Money moved between two of the user's wallets of the same currency (LM-033). No conversion. */
export const transfers = sqliteTable(
  'transfers',
  {
    id: text().primaryKey(),
    userId: text('user_id')
      .notNull()
      .references(() => users.id),
    fromWalletId: text('from_wallet_id')
      .notNull()
      .references(() => wallets.id),
    toWalletId: text('to_wallet_id')
      .notNull()
      .references(() => wallets.id),
    amountMinor: integer('amount_minor').notNull(),
    currency: currency(),
    note: text(),
    occurredAt: integer('occurred_at').notNull(),
    localDate: text('local_date').notNull(),
    /** Client-generated UUID: unique per user, makes POST /transfers idempotent. */
    clientId: text('client_id'),
    draftId: text('draft_id').references(() => assistantDrafts.id),
    deletedAt: integer('deleted_at'),
    createdAt: createdAt(),
  },
  (t) => [
    uniqueIndex('transfers_user_client_idx').on(t.userId, t.clientId),
    index('transfers_user_occurred_idx').on(t.userId, t.occurredAt),
    check('transfers_amount_positive', sql`${t.amountMinor} > 0`),
    check('transfers_distinct_wallets', sql`${t.fromWalletId} <> ${t.toWalletId}`),
  ],
);

/** Savings goal (LM-100). Progress is the sum of contributions, never a stored counter. */
export const savingsGoals = sqliteTable(
  'savings_goals',
  {
    id: text().primaryKey(),
    userId: text('user_id')
      .notNull()
      .references(() => users.id),
    name: text().notNull(),
    currency: currency(),
    targetMinor: integer('target_minor').notNull(),
    /** Optional YYYY-MM-DD. */
    targetDate: text('target_date'),
    createdAt: createdAt(),
  },
  (t) => [
    index('savings_goals_user_idx').on(t.userId),
    check('savings_goals_target_positive', sql`${t.targetMinor} > 0`),
  ],
);

/**
 * Money set aside for a goal from a wallet of the same currency. Prototype: a contribution records
 * an allocation and does not change the wallet balance (no transaction row).
 */
export const savingsContributions = sqliteTable(
  'savings_contributions',
  {
    id: text().primaryKey(),
    userId: text('user_id')
      .notNull()
      .references(() => users.id),
    goalId: text('goal_id')
      .notNull()
      .references(() => savingsGoals.id),
    walletId: text('wallet_id')
      .notNull()
      .references(() => wallets.id),
    amountMinor: integer('amount_minor').notNull(),
    currency: currency(),
    localDate: text('local_date').notNull(),
    /** Client-generated UUID: unique per user, makes the POST idempotent. */
    clientId: text('client_id').notNull(),
    createdAt: createdAt(),
  },
  (t) => [
    uniqueIndex('savings_contributions_user_client_idx').on(t.userId, t.clientId),
    index('savings_contributions_goal_idx').on(t.goalId),
    check('savings_contributions_amount_positive', sql`${t.amountMinor} > 0`),
  ],
);

/**
 * Receipt images kept in R2 only with the user's explicit consent (LM-111). Deleted by the user,
 * by account deletion, or by the scheduled retention purge after `retention_until`.
 */
export const receipts = sqliteTable(
  'receipts',
  {
    id: text().primaryKey(),
    userId: text('user_id')
      .notNull()
      .references(() => users.id),
    /** `receipts/<userId>/<id>` in the RECEIPTS bucket. */
    r2Key: text('r2_key').notNull(),
    mime: text({ enum: ['image/jpeg', 'image/png', 'image/webp'] }).notNull(),
    sizeBytes: integer('size_bytes').notNull(),
    /** Draft extracted from this image, if any (its confirmed transactions carry the same draft_id). */
    draftId: text('draft_id').references(() => assistantDrafts.id),
    consentAt: integer('consent_at').notNull(),
    retentionUntil: integer('retention_until').notNull(),
    createdAt: createdAt(),
  },
  (t) => [
    index('receipts_user_idx').on(t.userId),
    index('receipts_retention_idx').on(t.retentionUntil),
  ],
);

/**
 * Fixed one-minute request counters for burst limiting (LM-131). Key = `u:<userId>` for a valid
 * access token, otherwise `ip:<HMAC of the IP bucket>` (never the raw IP). Old windows are purged daily.
 */
export const rateLimits = sqliteTable(
  'rate_limits',
  {
    key: text().notNull(),
    windowStart: integer('window_start').notNull(),
    count: integer().notNull(),
  },
  (t) => [primaryKey({ columns: [t.key, t.windowStart] })],
);
