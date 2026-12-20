import { and, eq, isNull, sql } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { transactions, wallets } from '../../db/schema';
import { newId } from '../../lib/ids';
import type { Currency } from '../../lib/money';

export interface WalletBalance {
  id: string;
  name: string;
  currency: Currency;
  balanceMinor: number;
  archived: boolean;
}

const DEFAULT_WALLET_NAMES: Record<'km' | 'en', Record<Currency, string>> = {
  km: { KHR: 'សាច់ប្រាក់ រៀល', USD: 'សាច់ប្រាក់ ដុល្លារ' },
  en: { KHR: 'Cash KHR', USD: 'Cash USD' },
};

/** One cash wallet per currency (opening balance 0), named in the user's locale at registration. */
export function defaultWalletRows(userId: string, locale: 'km' | 'en', now: number) {
  return (['KHR', 'USD'] as const).map((currency) => ({
    id: newId('wal'),
    userId,
    name: DEFAULT_WALLET_NAMES[locale][currency],
    currency,
    openingBalanceMinor: 0,
    createdAt: now,
  }));
}

export function listActiveWallets(db: Db, userId: string) {
  return db
    .select({ id: wallets.id, name: wallets.name, currency: wallets.currency })
    .from(wallets)
    .where(and(eq(wallets.userId, userId), isNull(wallets.archivedAt)));
}

/**
 * Balance = opening balance + income - expense, computed in SQL on integer minor units.
 * Active wallets only unless `includeArchived`; `walletId` narrows to one wallet.
 */
export async function walletBalances(
  db: Db,
  userId: string,
  opts: { includeArchived?: boolean; walletId?: string } = {},
): Promise<WalletBalance[]> {
  const rows = await db
    .select({
      id: wallets.id,
      name: wallets.name,
      currency: wallets.currency,
      opening: wallets.openingBalanceMinor,
      archivedAt: wallets.archivedAt,
      net: sql<number>`coalesce(sum(case when ${transactions.type} = 'income' then ${transactions.amountMinor} else -${transactions.amountMinor} end), 0)`,
    })
    .from(wallets)
    .leftJoin(
      transactions,
      and(eq(transactions.walletId, wallets.id), isNull(transactions.deletedAt)),
    )
    .where(
      and(
        eq(wallets.userId, userId),
        opts.includeArchived ? undefined : isNull(wallets.archivedAt),
        opts.walletId ? eq(wallets.id, opts.walletId) : undefined,
      ),
    )
    .groupBy(wallets.id)
    .orderBy(wallets.createdAt, wallets.id);
  return rows.map((r) => ({
    id: r.id,
    name: r.name,
    currency: r.currency,
    balanceMinor: r.opening + Number(r.net),
    archived: r.archivedAt !== null,
  }));
}
