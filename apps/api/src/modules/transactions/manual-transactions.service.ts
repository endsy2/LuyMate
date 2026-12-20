import { and, desc, eq, gte, isNull, lt, lte, or, type SQL } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { categories, transactions, wallets } from '../../db/schema';
import { localDate } from '../../lib/dates';
import { AppError } from '../../lib/errors';
import { newId } from '../../lib/ids';
import { MAX_TRANSACTION_MINOR, type Currency } from '../../lib/money';
import { resolveCategory } from '../categories/categories.service';
import { occurredAtFor } from './transactions.service';

export interface TransactionFields {
  walletId: string;
  type: 'expense' | 'income';
  amountMinor: number;
  currency: Currency;
  /** System key or one of the caller's custom keys. */
  categoryKey: string;
  localDate: string;
  note: string | null;
}

const itemColumns = {
  id: transactions.id,
  clientId: transactions.clientId,
  walletId: transactions.walletId,
  type: transactions.type,
  amountMinor: transactions.amountMinor,
  currency: transactions.currency,
  categoryKey: categories.key,
  localDate: transactions.localDate,
  note: transactions.note,
  source: transactions.source,
  occurredAt: transactions.occurredAt,
  createdAt: transactions.createdAt,
  updatedAt: transactions.updatedAt,
  deletedAt: transactions.deletedAt,
};

function selectItems(db: Db, where: SQL | undefined) {
  return db
    .select(itemColumns)
    .from(transactions)
    .leftJoin(categories, eq(categories.id, transactions.categoryId))
    .where(where);
}

type Row = Awaited<ReturnType<typeof selectItems>>[number];
export type TransactionItem = Omit<Row, 'deletedAt' | 'occurredAt'>;
const toItem = ({ deletedAt: _d, occurredAt: _o, ...item }: Row): TransactionItem => item;

const notFound = () => new AppError(404, 'TRANSACTION_NOT_FOUND', 'Transaction not found');

/**
 * Business rules shared by create and update. Wallet must be the caller's, active, same currency.
 * Returns the resolved category id.
 */
export async function checkFields(
  db: Db,
  userId: string,
  t: TransactionFields,
  now: number,
  /** Editing a row in its current (possibly archived) wallet stays allowed. */
  allowArchivedWalletId?: string,
) {
  if (t.amountMinor > MAX_TRANSACTION_MINOR[t.currency])
    throw new AppError(400, 'AMOUNT_TOO_LARGE', 'Amount is above the allowed maximum');
  if (t.localDate > localDate(now))
    throw new AppError(400, 'FUTURE_DATE', 'Date cannot be in the future');
  const category = await resolveCategory(db, userId, t.categoryKey, t.type);
  const [wallet] = await db
    .select({ currency: wallets.currency })
    .from(wallets)
    .where(
      and(
        eq(wallets.id, t.walletId),
        eq(wallets.userId, userId),
        t.walletId === allowArchivedWalletId ? undefined : isNull(wallets.archivedAt),
      ),
    );
  // Another user's wallet is indistinguishable from a missing one.
  if (!wallet) throw new AppError(404, 'WALLET_NOT_FOUND', 'Wallet not found');
  if (wallet.currency !== t.currency)
    throw new AppError(409, 'CURRENCY_MISMATCH', 'Currency does not match the wallet currency');
  return category.id;
}

const byClientId = (db: Db, userId: string, clientId: string) =>
  selectItems(db, and(eq(transactions.userId, userId), eq(transactions.clientId, clientId)));

/**
 * Idempotent on (user, clientId): a repeat returns the stored row (200) without re-validating,
 * even if the repeated body differs. The unique index settles concurrent duplicates.
 */
export async function createTransaction(
  db: Db,
  userId: string,
  input: TransactionFields & { clientId: string },
  now: number,
): Promise<{ item: TransactionItem; created: boolean }> {
  const replay = async () => {
    const [row] = await byClientId(db, userId, input.clientId);
    if (!row) return undefined;
    if (row.deletedAt !== null) throw notFound();
    return { item: toItem(row), created: false };
  };
  const existing = await replay();
  if (existing) return existing;

  const categoryId = await checkFields(db, userId, input, now);
  const id = newId('tx');
  await db
    .insert(transactions)
    .values({
      id,
      userId,
      clientId: input.clientId,
      walletId: input.walletId,
      categoryId,
      type: input.type,
      amountMinor: input.amountMinor,
      currency: input.currency,
      note: input.note,
      occurredAt: occurredAtFor(input.localDate, now),
      localDate: input.localDate,
      source: 'manual',
      createdAt: now,
    })
    .onConflictDoNothing({ target: [transactions.userId, transactions.clientId] });
  const result = (await replay())!;
  return { ...result, created: result.item.id === id };
}

/** Cursor = base64url("<occurredAt>.<id>") of the last item; order is newest first. */
const encodeCursor = (r: { occurredAt: number; id: string }) =>
  btoa(`${r.occurredAt}.${r.id}`).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');

function decodeCursor(cursor: string) {
  try {
    const m = /^(\d{1,16})\.([A-Za-z0-9_]{1,64})$/.exec(
      atob(cursor.replace(/-/g, '+').replace(/_/g, '/')),
    );
    if (m) return { occurredAt: Number(m[1]), id: m[2]! };
  } catch {
    // fall through
  }
  throw new AppError(400, 'INVALID_CURSOR', 'Invalid cursor');
}

export async function listTransactions(
  db: Db,
  userId: string,
  q: {
    from?: string;
    to?: string;
    walletId?: string;
    categoryKey?: string;
    cursor?: string;
    limit: number;
  },
) {
  const after = q.cursor ? decodeCursor(q.cursor) : undefined;
  const rows = await selectItems(
    db,
    and(
      eq(transactions.userId, userId),
      isNull(transactions.deletedAt),
      isNull(transactions.transferId), // transfer legs are listed by /transfers
      q.from ? gte(transactions.localDate, q.from) : undefined,
      q.to ? lte(transactions.localDate, q.to) : undefined,
      q.walletId ? eq(transactions.walletId, q.walletId) : undefined,
      // The join only reaches system categories and the caller's own (their rows reference no others).
      q.categoryKey ? eq(categories.key, q.categoryKey) : undefined,
      after
        ? or(
            lt(transactions.occurredAt, after.occurredAt),
            and(eq(transactions.occurredAt, after.occurredAt), lt(transactions.id, after.id)),
          )
        : undefined,
    ),
  )
    .orderBy(desc(transactions.occurredAt), desc(transactions.id))
    .limit(q.limit + 1);
  const page = rows.slice(0, q.limit);
  const last = page[page.length - 1];
  return {
    items: page.map(toItem),
    nextCursor: rows.length > q.limit && last ? encodeCursor(last) : null,
  };
}

/** Transfer legs are only changed through /transfers, so both legs always stay in step. */
const activeRow = (userId: string, id: string) =>
  and(
    eq(transactions.id, id),
    eq(transactions.userId, userId),
    isNull(transactions.deletedAt),
    isNull(transactions.transferId),
  );

export async function updateTransaction(
  db: Db,
  userId: string,
  id: string,
  patch: Partial<TransactionFields>,
  now: number,
): Promise<TransactionItem> {
  const [row] = await selectItems(db, activeRow(userId, id));
  if (!row) throw notFound();
  const merged: TransactionFields = {
    walletId: patch.walletId ?? row.walletId,
    type: patch.type ?? row.type,
    amountMinor: patch.amountMinor ?? row.amountMinor,
    currency: patch.currency ?? row.currency,
    categoryKey: patch.categoryKey ?? row.categoryKey ?? `other_${row.type}`,
    localDate: patch.localDate ?? row.localDate,
    note: patch.note === undefined ? row.note : patch.note,
  };
  const categoryId = await checkFields(db, userId, merged, now, row.walletId);
  const result = await db
    .update(transactions)
    .set({
      walletId: merged.walletId,
      type: merged.type,
      amountMinor: merged.amountMinor,
      currency: merged.currency,
      categoryId,
      localDate: merged.localDate,
      occurredAt:
        merged.localDate === row.localDate ? row.occurredAt : occurredAtFor(merged.localDate, now),
      note: merged.note,
      updatedAt: now,
    })
    // Only if nobody changed the row since we read it: a concurrent edit is reported, never overwritten.
    .where(
      and(
        activeRow(userId, id),
        row.updatedAt === null
          ? isNull(transactions.updatedAt)
          : eq(transactions.updatedAt, row.updatedAt),
      ),
    );
  if (result.meta.changes !== 1) {
    const [still] = await selectItems(db, activeRow(userId, id));
    if (!still) throw notFound();
    throw new AppError(409, 'EDIT_CONFLICT', 'Transaction changed meanwhile; reload and retry');
  }
  const [updated] = await selectItems(db, activeRow(userId, id));
  return toItem(updated!);
}

/** Soft delete: sets deleted_at, so summaries and balances stop counting the row. */
export async function deleteTransaction(db: Db, userId: string, id: string, now: number) {
  const result = await db
    .update(transactions)
    .set({ deletedAt: now, updatedAt: now })
    .where(activeRow(userId, id));
  if (result.meta.changes !== 1) throw notFound();
}
