import type { Db } from '../../db/client';
import { dayStartUtc, localDate } from '../../lib/dates';
import { sumByCurrency, type Currency } from '../../lib/money';
import { periodTotals } from './transactions.repository';
export interface PeriodSummary {
  from: string;
  to: string;
  /** Per-currency totals. USD and KHR are never added together. */
  expense: Record<Currency, number>;
  income: Record<Currency, number>;
  byCategory: Array<{
    categoryKey: string;
    nameKm: string;
    nameEn: string;
    currency: Currency;
    totalMinor: number;
  }>;
  transactionCount: number;
}

export async function summarizePeriod(
  db: Db,
  userId: string,
  from: string,
  to: string,
): Promise<PeriodSummary> {
  const rows = await periodTotals(db, userId, from, to);
  const pick = (type: 'expense' | 'income') =>
    sumByCurrency(
      rows
        .filter((r) => r.type === type)
        .map((r) => ({ amountMinor: r.totalMinor, currency: r.currency })),
    );
  return {
    from,
    to,
    expense: pick('expense'),
    income: pick('income'),
    byCategory: rows
      .filter((r) => r.type === 'expense')
      .map((r) => ({
        categoryKey: r.categoryKey ?? 'other_expense',
        nameKm: r.nameKm ?? 'ចំណាយផ្សេងៗ',
        nameEn: r.nameEn ?? 'Other expense',
        currency: r.currency,
        totalMinor: r.totalMinor,
      }))
      .sort((a, b) => b.totalMinor - a.totalMinor),
    transactionCount: rows.reduce((n, r) => n + r.count, 0),
  };
}

// ---------------------------------------------------------------------------

/** Today uses the current instant; past days are recorded at local noon. */
export const occurredAtFor = (date: string, now: number) =>
  date === localDate(now) ? now : dayStartUtc(date) + 12 * 3600_000;
