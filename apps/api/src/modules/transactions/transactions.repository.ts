import { and, between, desc, eq, isNull, sql } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { categories, transactions } from '../../db/schema';
import type { Currency } from '../../lib/money';

export interface PeriodTotalsRow {
  type: 'expense' | 'income';
  currency: Currency;
  categoryKey: string | null;
  nameKm: string | null;
  nameEn: string | null;
  totalMinor: number;
  count: number;
}

/** Totals grouped by type, currency and category for an inclusive local-date range. */
export async function periodTotals(
  db: Db,
  userId: string,
  from: string,
  to: string,
): Promise<PeriodTotalsRow[]> {
  const rows = await db
    .select({
      type: transactions.type,
      currency: transactions.currency,
      categoryKey: categories.key,
      nameKm: categories.nameKm,
      nameEn: categories.nameEn,
      totalMinor: sql<number>`sum(${transactions.amountMinor})`,
      count: sql<number>`count(*)`,
    })
    .from(transactions)
    .leftJoin(categories, eq(categories.id, transactions.categoryId))
    .where(
      and(
        eq(transactions.userId, userId),
        isNull(transactions.deletedAt),
        isNull(transactions.transferId), // moving money between own wallets is not spending
        between(transactions.localDate, from, to),
      ),
    )
    .groupBy(transactions.type, transactions.currency, categories.id);
  return rows.map((r) => ({ ...r, totalMinor: Number(r.totalMinor), count: Number(r.count) }));
}

export function recentTransactions(db: Db, userId: string, from: string, to: string, limit = 20) {
  return db
    .select({
      id: transactions.id,
      type: transactions.type,
      amountMinor: transactions.amountMinor,
      currency: transactions.currency,
      categoryKey: categories.key,
      note: transactions.note,
      localDate: transactions.localDate,
    })
    .from(transactions)
    .leftJoin(categories, eq(categories.id, transactions.categoryId))
    .where(
      and(
        eq(transactions.userId, userId),
        isNull(transactions.deletedAt),
        isNull(transactions.transferId), // moving money between own wallets is not spending
        between(transactions.localDate, from, to),
      ),
    )
    .orderBy(desc(transactions.occurredAt))
    .limit(limit);
}
