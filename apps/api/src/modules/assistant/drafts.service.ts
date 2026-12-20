import { and, eq, inArray, isNull, sql } from 'drizzle-orm';
import { z } from 'zod';
import {
  draftTransactionSchema,
  draftTransferSchema,
  type DraftTransaction,
} from '../../ai/schemas/transaction.schema';
import {
  DRAFT_TTL_MS,
  serializePayload,
  type DraftPayload,
} from '../../ai/tools/prepare-transaction.tool';
import type { Db } from '../../db/client';
import { assistantDrafts, transactions, wallets } from '../../db/schema';
import { AppError } from '../../lib/errors';
import { sumByCurrency, type Currency } from '../../lib/money';
import { findCategory } from '../categories/categories.service';
import { checkFields } from '../transactions/manual-transactions.service';
import { occurredAtFor } from '../transactions/transactions.service';
import { checkTransfer, transferStatements } from '../transfers/transfers.service';

const targetSchema = draftTransactionSchema
  .omit({ amountSource: true })
  .extend({ id: z.string(), note: z.string().max(200).nullable() });
const version = z.int().nullable();
const payloadSchemas = {
  transfer: z.object({ kind: z.literal('transfer'), transfer: draftTransferSchema }),
  update: z.object({
    kind: z.literal('update'),
    target: targetSchema,
    version,
    transaction: draftTransactionSchema,
  }),
  delete: z.object({ kind: z.literal('delete'), target: targetSchema, version }),
};

/** Re-validates a stored payload; transactions drafts are stored as a bare array. */
export function parseDraftPayload(
  kind: 'transactions' | 'transfer' | 'update' | 'delete',
  payload: string,
): DraftPayload {
  const json: unknown = JSON.parse(payload);
  if (kind === 'transactions')
    return { kind, transactions: z.array(draftTransactionSchema).min(1).parse(json) };
  return payloadSchemas[kind].parse(json);
}

async function loadDraft(db: Db, userId: string, draftId: string) {
  const [draft] = await db
    .select()
    .from(assistantDrafts)
    .where(and(eq(assistantDrafts.id, draftId), eq(assistantDrafts.userId, userId)));
  // Another user's draft is indistinguishable from a missing one.
  if (!draft) throw new AppError(404, 'DRAFT_NOT_FOUND', 'Draft not found');
  return { ...draft, parsed: parseDraftPayload(draft.kind, draft.payload) };
}

// ---------------------------------------------------------------------------
// Editing a pending draft (LM-051)
// ---------------------------------------------------------------------------

/**
 * Replaces the items of the caller's pending transactions draft. Every item is checked with the
 * same rules as a manual transaction (wallet owned + active + same currency, category kind, no
 * future date, amount ceiling). Amounts that differ from the item at the same index become
 * amountSource "user". The draft gets a fresh 15-minute expiry. Nothing is written to `transactions`.
 */
export async function editDraft(
  db: Db,
  userId: string,
  draftId: string,
  items: Array<Omit<DraftTransaction, 'amountSource'>>,
  now: number,
) {
  const draft = await loadDraft(db, userId, draftId);
  if (draft.status === 'confirmed')
    throw new AppError(409, 'DRAFT_ALREADY_CONFIRMED', 'Draft was already confirmed');
  if (draft.expiresAt < now)
    throw new AppError(410, 'DRAFT_EXPIRED', 'Draft expired; please ask again');
  if (draft.parsed.kind !== 'transactions')
    throw new AppError(409, 'DRAFT_NOT_EDITABLE', 'Only transaction drafts can be edited');

  const before = draft.parsed.transactions;
  for (const item of items) await checkFields(db, userId, item, now);
  const edited: DraftTransaction[] = items.map((item, i) => {
    const old = before[i];
    const same = old && old.amountMinor === item.amountMinor && old.currency === item.currency;
    return { ...item, amountSource: same ? old.amountSource : 'user' };
  });
  const expiresAt = now + DRAFT_TTL_MS;
  const result = await db
    .update(assistantDrafts)
    .set({
      payload: serializePayload({ kind: 'transactions', transactions: edited }),
      expiresAt,
      // A confirm that read the old version now writes nothing (DRAFT_CHANGED).
      version: sql`${assistantDrafts.version} + 1`,
    })
    .where(
      and(
        eq(assistantDrafts.id, draftId),
        eq(assistantDrafts.userId, userId),
        eq(assistantDrafts.status, 'pending'),
      ),
    );
  // Confirmed between our read and write: the confirmed version wins.
  if (result.meta.changes !== 1)
    throw new AppError(409, 'DRAFT_ALREADY_CONFIRMED', 'Draft was already confirmed');
  return { id: draftId, expiresAt, transactions: edited };
}

// ---------------------------------------------------------------------------
// Confirming a draft
// ---------------------------------------------------------------------------

/** What the confirmation message describes; always taken from the confirmed draft. */
export type ConfirmSummary =
  | {
      kind: 'transactions';
      totals: { expense: Record<Currency, number>; income: Record<Currency, number> };
    }
  | { kind: 'transfer'; amountMinor: number; currency: Currency }
  | { kind: 'update'; amountMinor: number; currency: Currency }
  | { kind: 'delete'; amountMinor: number; currency: Currency };

export interface ConfirmResult {
  draftId: string;
  replayed: boolean;
  transactionIds: string[];
  summary: ConfirmSummary;
}

function summarize(p: DraftPayload): ConfirmSummary {
  switch (p.kind) {
    case 'transactions':
      return {
        kind: 'transactions',
        totals: {
          expense: sumByCurrency(p.transactions.filter((t) => t.type === 'expense')),
          income: sumByCurrency(p.transactions.filter((t) => t.type === 'income')),
        },
      };
    case 'transfer':
      return {
        kind: 'transfer',
        amountMinor: p.transfer.amountMinor,
        currency: p.transfer.currency,
      };
    case 'update':
      return {
        kind: 'update',
        amountMinor: p.transaction.amountMinor,
        currency: p.transaction.currency,
      };
    case 'delete':
      return { kind: 'delete', amountMinor: p.target.amountMinor, currency: p.target.currency };
  }
}

/** Confirms only the pending draft version that was read; an edit in between makes it a no-op. */
const markConfirmed = (
  db: Db,
  draft: { id: string; version: number },
  now: number,
  extra?: ReturnType<typeof sql>,
) =>
  db
    .update(assistantDrafts)
    .set({ status: 'confirmed', confirmedAt: now })
    .where(
      and(
        eq(assistantDrafts.id, draft.id),
        eq(assistantDrafts.status, 'pending'),
        eq(assistantDrafts.version, draft.version),
        extra,
      ),
    );

/**
 * Idempotent: rows get deterministic ids derived from the draft id and are written with
 * ON CONFLICT DO NOTHING (or guarded updates) in the same D1 batch that marks the draft confirmed,
 * so retries and concurrent confirms never apply a draft twice.
 */
export async function confirmDraft(
  db: Db,
  userId: string,
  draftId: string,
  now: number,
): Promise<ConfirmResult> {
  const draft = await loadDraft(db, userId, draftId);
  const p = draft.parsed;
  const summary = summarize(p);
  const result = (transactionIds: string[], replayed: boolean): ConfirmResult => ({
    draftId,
    replayed,
    transactionIds: [...transactionIds].sort(),
    summary,
  });

  if (draft.status === 'confirmed') {
    if (p.kind === 'update' || p.kind === 'delete') return result([p.target.id], true);
    const existing = await db
      .select({ id: transactions.id })
      .from(transactions)
      .where(and(eq(transactions.draftId, draftId), eq(transactions.userId, userId)));
    return result(
      existing.map((r) => r.id),
      true,
    );
  }
  if (draft.expiresAt < now)
    throw new AppError(410, 'DRAFT_EXPIRED', 'Draft expired; please ask again');

  switch (p.kind) {
    case 'transactions':
      return result(await confirmTransactions(db, userId, draft, p.transactions, now), false);
    case 'transfer': {
      const transferId = `${draftId}_t`;
      await checkTransfer(db, userId, p.transfer, now);
      await db.batch([
        markConfirmed(db, draft, now),
        ...transferStatements(
          db,
          userId,
          { ...p.transfer, id: transferId, draftId, source: draft.source },
          now,
        ),
      ]);
      return result([`${transferId}_out`, `${transferId}_in`], false);
    }
    case 'update':
    case 'delete':
      await confirmChange(db, userId, draft, p, now);
      return result([p.target.id], false);
  }
}

async function confirmTransactions(
  db: Db,
  userId: string,
  draft: { id: string; version: number; source: 'assistant' | 'voice' | 'receipt' },
  items: DraftTransaction[],
  now: number,
) {
  // Re-check wallet ownership and currency at confirmation time.
  const walletIds = [...new Set(items.map((t) => t.walletId))];
  const owned = await db
    .select({ id: wallets.id, currency: wallets.currency })
    .from(wallets)
    .where(
      and(eq(wallets.userId, userId), inArray(wallets.id, walletIds), isNull(wallets.archivedAt)),
    );
  for (const t of items) {
    const w = owned.find((o) => o.id === t.walletId);
    if (!w || w.currency !== t.currency)
      throw new AppError(409, 'WALLET_MISMATCH', 'Wallet is no longer valid');
  }
  // Category keys are resolved per user (system or the user's own custom category).
  const categoryIds = new Map<string, string>();
  for (const key of new Set(items.map((t) => t.categoryKey))) {
    const category = await findCategory(db, userId, key);
    if (!category) throw new AppError(400, 'UNKNOWN_CATEGORY', 'Category not found');
    categoryIds.set(key, category.id);
  }

  const txIds = items.map((_, i) => `${draft.id}_${i}`);
  // Each row is written only if this draft row is now confirmed at `now` with the version we read,
  // so a confirm that lost a race with an edit (or another confirm of an older version) writes
  // nothing. Deterministic ids + ON CONFLICT DO NOTHING keep concurrent identical confirms single.
  const thisConfirm = and(
    eq(assistantDrafts.id, draft.id),
    eq(assistantDrafts.userId, userId),
    eq(assistantDrafts.status, 'confirmed'),
    eq(assistantDrafts.confirmedAt, now),
    eq(assistantDrafts.version, draft.version),
  );
  // INSERT … SELECT <values> FROM the draft row: no matching draft row, no insert.
  // Drizzle requires every column of `transactions`, in schema order.
  const inserts = items.map((t, i) =>
    db
      .insert(transactions)
      .select(
        db
          .select({
            id: sql<string>`${txIds[i]}`.as('id'),
            userId: sql<string>`${userId}`.as('user_id'),
            walletId: sql<string>`${t.walletId}`.as('wallet_id'),
            categoryId: sql<string>`${categoryIds.get(t.categoryKey)!}`.as('category_id'),
            type: sql<'expense' | 'income'>`${t.type}`.as('type'),
            amountMinor: sql<number>`${t.amountMinor}`.as('amount_minor'),
            currency: sql<Currency>`${t.currency}`.as('currency'),
            note: sql<string | null>`${t.note}`.as('note'),
            occurredAt: sql<number>`${occurredAtFor(t.localDate, now)}`.as('occurred_at'),
            localDate: sql<string>`${t.localDate}`.as('local_date'),
            source: sql<'assistant' | 'voice' | 'receipt'>`${draft.source}`.as('source'),
            draftId: sql<string>`${draft.id}`.as('draft_id'),
            clientId: sql<string | null>`null`.as('client_id'),
            transferId: sql<string | null>`null`.as('transfer_id'),
            deletedAt: sql<number | null>`null`.as('deleted_at'),
            updatedAt: sql<number | null>`null`.as('updated_at'),
            createdAt: sql<number>`${now}`.as('created_at'),
          })
          .from(assistantDrafts)
          .where(thisConfirm),
      )
      .onConflictDoNothing(),
  );
  const [marked] = await db.batch([markConfirmed(db, draft, now), ...inserts]);
  if (marked.meta.changes === 1) return txIds;

  const [again] = await db
    .select({ status: assistantDrafts.status, version: assistantDrafts.version })
    .from(assistantDrafts)
    .where(eq(assistantDrafts.id, draft.id));
  // A concurrent confirm of the same version applied exactly these rows.
  if (again?.status === 'confirmed' && again.version === draft.version) return txIds;
  throw new AppError(409, 'DRAFT_CHANGED', 'Draft changed meanwhile; please review it again');
}

/**
 * Update/delete of one existing transaction (LM-054). Applies only if the row is still the
 * caller's, not deleted, not a transfer leg and unchanged since the preview (same `updated_at`).
 * The draft is marked confirmed and the row changed in one batch, both guarded by that condition.
 */
async function confirmChange(
  db: Db,
  userId: string,
  draft: { id: string; version: number },
  p: Extract<DraftPayload, { kind: 'update' | 'delete' }>,
  now: number,
) {
  const unchanged = and(
    eq(transactions.id, p.target.id),
    eq(transactions.userId, userId),
    isNull(transactions.deletedAt),
    isNull(transactions.transferId),
    p.version === null ? isNull(transactions.updatedAt) : eq(transactions.updatedAt, p.version),
  );
  let set: Partial<typeof transactions.$inferInsert> = { deletedAt: now, updatedAt: now };
  if (p.kind === 'update') {
    const t = p.transaction;
    const categoryId = await checkFields(db, userId, t, now, p.target.walletId);
    set = {
      amountMinor: t.amountMinor,
      currency: t.currency,
      categoryId,
      localDate: t.localDate,
      // The note is left as it is (drafts never carry a user note into an update).
      occurredAt: t.localDate === p.target.localDate ? undefined : occurredAtFor(t.localDate, now),
      updatedAt: now,
    };
  }
  const [marked] = await db.batch([
    markConfirmed(db, draft, now, sql`exists (select 1 from ${transactions} where ${unchanged})`),
    db
      .update(transactions)
      .set(set)
      .where(
        and(
          unchanged,
          sql`exists (select 1 from ${assistantDrafts} where ${assistantDrafts.id} = ${draft.id} and ${assistantDrafts.confirmedAt} = ${now})`,
        ),
      ),
  ]);
  if (marked.meta.changes === 1) return;

  const [again] = await db
    .select({ status: assistantDrafts.status })
    .from(assistantDrafts)
    .where(eq(assistantDrafts.id, draft.id));
  if (again?.status === 'confirmed') return; // a concurrent confirm applied it
  const [row] = await db
    .select({ id: transactions.id })
    .from(transactions)
    .where(
      and(
        eq(transactions.id, p.target.id),
        eq(transactions.userId, userId),
        isNull(transactions.deletedAt),
      ),
    );
  if (!row) throw new AppError(404, 'TRANSACTION_NOT_FOUND', 'Transaction not found');
  throw new AppError(409, 'EDIT_CONFLICT', 'Transaction changed meanwhile; please ask again');
}
