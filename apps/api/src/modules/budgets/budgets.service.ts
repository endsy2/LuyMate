import { and, asc, between, eq, isNull, sql } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { budgets, categories, transactions } from '../../db/schema';
import { monthRange } from '../../lib/dates';
import { AppError } from '../../lib/errors';
import { newId } from '../../lib/ids';
import { MAX_TRANSACTION_MINOR, type Currency } from '../../lib/money';
import { resolveCategory } from '../categories/categories.service';

export interface BudgetStatus {
  id: string;
  categoryKey: string;
  nameKm: string;
  nameEn: string;
  currency: Currency;
  month: string;
  limitMinor: number;
  /** Non-deleted expenses in this category, currency and month. Other currencies never count. */
  spentMinor: number;
  /** limit − spent; negative when over budget. */
  remainingMinor: number;
}

/** Budgets of one month with spent/remaining computed in SQL from transactions (minor units). */
export async function listBudgets(
  db: Db,
  userId: string,
  month: string,
  only?: { id?: string; categoryKey?: string },
): Promise<BudgetStatus[]> {
  const { from, to } = monthRange(month);
  const rows = await db
    .select({
      id: budgets.id,
      categoryKey: categories.key,
      nameKm: categories.nameKm,
      nameEn: categories.nameEn,
      currency: budgets.currency,
      month: budgets.month,
      limitMinor: budgets.limitMinor,
      spentMinor: sql<number>`coalesce(sum(${transactions.amountMinor}), 0)`,
    })
    .from(budgets)
    .innerJoin(categories, eq(categories.id, budgets.categoryId))
    .leftJoin(
      transactions,
      and(
        eq(transactions.userId, budgets.userId),
        eq(transactions.categoryId, budgets.categoryId),
        eq(transactions.currency, budgets.currency),
        eq(transactions.type, 'expense'),
        isNull(transactions.deletedAt),
        between(transactions.localDate, from, to),
      ),
    )
    .where(
      and(
        eq(budgets.userId, userId),
        eq(budgets.month, month),
        only?.id ? eq(budgets.id, only.id) : undefined,
        only?.categoryKey ? eq(categories.key, only.categoryKey) : undefined,
      ),
    )
    .groupBy(budgets.id)
    .orderBy(asc(budgets.createdAt), asc(categories.key), asc(budgets.currency));
  return rows.map((r) => {
    const spentMinor = Number(r.spentMinor);
    return { ...r, spentMinor, remainingMinor: r.limitMinor - spentMinor };
  });
}

/** Create or replace the limit for (category, currency, month). Expense categories only. */
export async function upsertBudget(
  db: Db,
  userId: string,
  input: { categoryKey: string; currency: Currency; month: string; limitMinor: number },
  now: number,
) {
  if (input.limitMinor > MAX_TRANSACTION_MINOR[input.currency])
    throw new AppError(400, 'AMOUNT_TOO_LARGE', 'Limit is above the allowed maximum');
  const category = await resolveCategory(db, userId, input.categoryKey, 'expense');
  const [row] = await db
    .insert(budgets)
    .values({
      id: newId('bud'),
      userId,
      categoryId: category.id,
      currency: input.currency,
      month: input.month,
      limitMinor: input.limitMinor,
      createdAt: now,
    })
    .onConflictDoUpdate({
      target: [budgets.userId, budgets.categoryId, budgets.currency, budgets.month],
      set: { limitMinor: input.limitMinor, updatedAt: now },
    })
    .returning({ id: budgets.id });
  const [status] = await listBudgets(db, userId, input.month, { id: row!.id });
  return status!;
}

export async function deleteBudget(db: Db, userId: string, id: string) {
  const result = await db
    .delete(budgets)
    .where(and(eq(budgets.id, id), eq(budgets.userId, userId)));
  if (result.meta.changes !== 1) throw new AppError(404, 'BUDGET_NOT_FOUND', 'Budget not found');
}
