import { and, eq, sql } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { savingsContributions, transactions, wallets } from '../../db/schema';
import { AppError } from '../../lib/errors';
import { newId } from '../../lib/ids';
import { MAX_TRANSACTION_MINOR, type Currency } from '../../lib/money';
import { walletBalances } from './wallets.repository';

const notFound = () => new AppError(404, 'WALLET_NOT_FOUND', 'Wallet not found');

async function getWallet(db: Db, userId: string, id: string) {
  const [wallet] = await walletBalances(db, userId, { includeArchived: true, walletId: id });
  if (!wallet) throw notFound();
  return wallet;
}

export async function createWallet(
  db: Db,
  userId: string,
  input: { name: string; currency: Currency; openingBalanceMinor: number },
  now: number,
) {
  if (input.openingBalanceMinor > MAX_TRANSACTION_MINOR[input.currency])
    throw new AppError(400, 'AMOUNT_TOO_LARGE', 'Opening balance is above the allowed maximum');
  const id = newId('wal');
  await db.insert(wallets).values({ id, userId, ...input, createdAt: now });
  return getWallet(db, userId, id);
}

/** Rename and/or archive (archived: true) or restore (archived: false). Currency never changes. */
export async function updateWallet(
  db: Db,
  userId: string,
  id: string,
  patch: { name?: string; archived?: boolean },
  now: number,
) {
  const result = await db
    .update(wallets)
    .set({
      name: patch.name,
      // Re-archiving keeps the original archive time.
      archivedAt:
        patch.archived === undefined
          ? undefined
          : patch.archived
            ? sql`coalesce(${wallets.archivedAt}, ${now})`
            : null,
    })
    .where(and(eq(wallets.id, id), eq(wallets.userId, userId)));
  if (result.meta.changes !== 1) throw notFound();
  return getWallet(db, userId, id);
}

/**
 * Deletes a wallet that was never used; a wallet with any transaction (even deleted ones, which
 * still reference it) or savings contribution is archived instead so its history stays intact.
 */
export async function deleteWallet(db: Db, userId: string, id: string, now: number) {
  await getWallet(db, userId, id);
  const [used] = await db
    .select({ id: transactions.id })
    .from(transactions)
    .where(and(eq(transactions.walletId, id), eq(transactions.userId, userId)))
    .limit(1);
  const [contributed] = await db
    .select({ id: savingsContributions.id })
    .from(savingsContributions)
    .where(and(eq(savingsContributions.walletId, id), eq(savingsContributions.userId, userId)))
    .limit(1);
  if (used || contributed) {
    await updateWallet(db, userId, id, { archived: true }, now);
    return { deleted: false, archived: true };
  }
  await db.delete(wallets).where(and(eq(wallets.id, id), eq(wallets.userId, userId)));
  return { deleted: true, archived: false };
}

export const listWallets = (db: Db, userId: string) =>
  walletBalances(db, userId, { includeArchived: true });
