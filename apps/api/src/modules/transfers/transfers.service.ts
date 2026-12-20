import { and, desc, eq, inArray, isNull } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { transactions, transfers, wallets } from '../../db/schema';
import { localDate } from '../../lib/dates';
import { AppError } from '../../lib/errors';
import { newId } from '../../lib/ids';
import { MAX_TRANSACTION_MINOR, type Currency } from '../../lib/money';
import { occurredAtFor } from '../transactions/transactions.service';

export interface TransferFields {
  fromWalletId: string;
  toWalletId: string;
  amountMinor: number;
  currency: Currency;
  localDate: string;
  note: string | null;
}

const columns = {
  id: transfers.id,
  clientId: transfers.clientId,
  fromWalletId: transfers.fromWalletId,
  toWalletId: transfers.toWalletId,
  amountMinor: transfers.amountMinor,
  currency: transfers.currency,
  localDate: transfers.localDate,
  note: transfers.note,
  createdAt: transfers.createdAt,
};
export type TransferItem = { [K in keyof typeof columns]: (typeof transfers.$inferSelect)[K] };

const notFound = () => new AppError(404, 'TRANSFER_NOT_FOUND', 'Transfer not found');

/**
 * Both wallets must be the caller's, active, different, and in the transfer's currency.
 * There is no currency conversion: a KHR ↔ USD transfer is a 409.
 */
export async function checkTransfer(db: Db, userId: string, t: TransferFields, now: number) {
  if (t.fromWalletId === t.toWalletId)
    throw new AppError(400, 'SAME_WALLET', 'Choose two different wallets');
  if (t.amountMinor > MAX_TRANSACTION_MINOR[t.currency])
    throw new AppError(400, 'AMOUNT_TOO_LARGE', 'Amount is above the allowed maximum');
  if (t.localDate > localDate(now))
    throw new AppError(400, 'FUTURE_DATE', 'Date cannot be in the future');
  const found = await db
    .select({ id: wallets.id, currency: wallets.currency })
    .from(wallets)
    .where(
      and(
        eq(wallets.userId, userId),
        inArray(wallets.id, [t.fromWalletId, t.toWalletId]),
        isNull(wallets.archivedAt),
      ),
    );
  if (found.length !== 2) throw new AppError(404, 'WALLET_NOT_FOUND', 'Wallet not found');
  if (found.some((w) => w.currency !== t.currency))
    throw new AppError(
      409,
      'CURRENCY_MISMATCH',
      'Transfers need two wallets in the same currency; there is no conversion',
    );
}

/**
 * Statements that write a transfer and its two legs. Run them in one D1 batch so balances on both
 * wallets change atomically. Deterministic ids + ON CONFLICT DO NOTHING make a retry harmless.
 */
export function transferStatements(
  db: Db,
  userId: string,
  t: TransferFields & {
    id: string;
    clientId?: string;
    draftId?: string;
    source: 'manual' | 'assistant' | 'voice' | 'receipt';
  },
  now: number,
) {
  const occurredAt = occurredAtFor(t.localDate, now);
  const leg = (suffix: 'out' | 'in') => ({
    id: `${t.id}_${suffix}`,
    userId,
    walletId: suffix === 'out' ? t.fromWalletId : t.toWalletId,
    categoryId: null,
    type: suffix === 'out' ? ('expense' as const) : ('income' as const),
    amountMinor: t.amountMinor,
    currency: t.currency,
    note: t.note,
    occurredAt,
    localDate: t.localDate,
    source: t.source,
    draftId: t.draftId ?? null,
    transferId: t.id,
    createdAt: now,
  });
  return [
    db
      .insert(transfers)
      .values({
        id: t.id,
        userId,
        fromWalletId: t.fromWalletId,
        toWalletId: t.toWalletId,
        amountMinor: t.amountMinor,
        currency: t.currency,
        note: t.note,
        occurredAt,
        localDate: t.localDate,
        clientId: t.clientId ?? null,
        draftId: t.draftId ?? null,
        createdAt: now,
      })
      .onConflictDoNothing(),
    db
      .insert(transactions)
      .values([leg('out'), leg('in')])
      .onConflictDoNothing(),
  ] as const;
}

const byClientId = (db: Db, userId: string, clientId: string) =>
  db
    .select({ ...columns, deletedAt: transfers.deletedAt })
    .from(transfers)
    .where(and(eq(transfers.userId, userId), eq(transfers.clientId, clientId)));

/** Idempotent on (user, clientId): a repeat returns the stored transfer (200). */
export async function createTransfer(
  db: Db,
  userId: string,
  input: TransferFields & { clientId: string },
  now: number,
): Promise<{ item: TransferItem; created: boolean }> {
  const replay = async () => {
    const [row] = await byClientId(db, userId, input.clientId);
    if (!row) return undefined;
    if (row.deletedAt !== null) throw notFound();
    const { deletedAt: _d, ...item } = row;
    return { item, created: false };
  };
  const existing = await replay();
  if (existing) return existing;

  await checkTransfer(db, userId, input, now);
  const id = newId('trf');
  try {
    await db.batch(transferStatements(db, userId, { ...input, id, source: 'manual' }, now));
  } catch (err) {
    // A concurrent request with the same clientId won: its transfer exists, our legs hit the FK.
    const raced = await replay();
    if (raced) return raced;
    throw err;
  }
  const result = (await replay())!;
  return { ...result, created: result.item.id === id };
}

export async function listTransfers(db: Db, userId: string, limit: number) {
  const items = await db
    .select(columns)
    .from(transfers)
    .where(and(eq(transfers.userId, userId), isNull(transfers.deletedAt)))
    .orderBy(desc(transfers.occurredAt), desc(transfers.id))
    .limit(limit);
  return { items };
}

/** Soft-deletes the transfer and both legs in one batch, so both balances revert together. */
export async function deleteTransfer(db: Db, userId: string, id: string, now: number) {
  const [res] = await db.batch([
    db
      .update(transfers)
      .set({ deletedAt: now })
      .where(and(eq(transfers.id, id), eq(transfers.userId, userId), isNull(transfers.deletedAt))),
    db
      .update(transactions)
      .set({ deletedAt: now, updatedAt: now })
      .where(
        and(
          eq(transactions.transferId, id),
          eq(transactions.userId, userId),
          isNull(transactions.deletedAt),
        ),
      ),
  ]);
  if (res.meta.changes !== 1) throw notFound();
}
