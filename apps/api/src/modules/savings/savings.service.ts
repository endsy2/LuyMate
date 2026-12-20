import { and, asc, eq, isNull, sql } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { savingsContributions, savingsGoals, wallets } from '../../db/schema';
import { localDate } from '../../lib/dates';
import { AppError } from '../../lib/errors';
import { newId } from '../../lib/ids';
import { MAX_TRANSACTION_MINOR, type Currency } from '../../lib/money';

const notFound = () => new AppError(404, 'GOAL_NOT_FOUND', 'Savings goal not found');

/** Goals with progress in minor units of each goal's own currency. */
export async function listGoals(db: Db, userId: string, goalId?: string) {
  const rows = await db
    .select({
      id: savingsGoals.id,
      name: savingsGoals.name,
      currency: savingsGoals.currency,
      targetMinor: savingsGoals.targetMinor,
      targetDate: savingsGoals.targetDate,
      createdAt: savingsGoals.createdAt,
      savedMinor: sql<number>`coalesce(sum(${savingsContributions.amountMinor}), 0)`,
    })
    .from(savingsGoals)
    .leftJoin(savingsContributions, eq(savingsContributions.goalId, savingsGoals.id))
    .where(and(eq(savingsGoals.userId, userId), goalId ? eq(savingsGoals.id, goalId) : undefined))
    .groupBy(savingsGoals.id)
    .orderBy(asc(savingsGoals.createdAt), asc(savingsGoals.id));
  return rows.map((r) => {
    const savedMinor = Number(r.savedMinor);
    return { ...r, savedMinor, remainingMinor: Math.max(0, r.targetMinor - savedMinor) };
  });
}

async function getGoal(db: Db, userId: string, id: string) {
  const [goal] = await listGoals(db, userId, id);
  if (!goal) throw notFound();
  return goal;
}

export async function createGoal(
  db: Db,
  userId: string,
  input: { name: string; currency: Currency; targetMinor: number; targetDate: string | null },
  now: number,
) {
  if (input.targetMinor > MAX_TRANSACTION_MINOR[input.currency])
    throw new AppError(400, 'AMOUNT_TOO_LARGE', 'Target is above the allowed maximum');
  const id = newId('sav');
  await db.insert(savingsGoals).values({ id, userId, ...input, createdAt: now });
  return getGoal(db, userId, id);
}

/**
 * Idempotent on (user, clientId). The wallet must be the caller's, active, and in the goal's
 * currency (409 CURRENCY_MISMATCH otherwise; no conversion).
 */
export async function contribute(
  db: Db,
  userId: string,
  goalId: string,
  input: { clientId: string; walletId: string; amountMinor: number; localDate?: string },
  now: number,
) {
  const goal = await getGoal(db, userId, goalId);
  const [existing] = await db
    .select({ goalId: savingsContributions.goalId })
    .from(savingsContributions)
    .where(
      and(
        eq(savingsContributions.userId, userId),
        eq(savingsContributions.clientId, input.clientId),
      ),
    );
  if (existing) return { goal: await getGoal(db, userId, existing.goalId), created: false };

  if (input.amountMinor > MAX_TRANSACTION_MINOR[goal.currency])
    throw new AppError(400, 'AMOUNT_TOO_LARGE', 'Amount is above the allowed maximum');
  const date = input.localDate ?? localDate(now);
  if (date > localDate(now)) throw new AppError(400, 'FUTURE_DATE', 'Date cannot be in the future');
  const [wallet] = await db
    .select({ currency: wallets.currency })
    .from(wallets)
    .where(
      and(eq(wallets.id, input.walletId), eq(wallets.userId, userId), isNull(wallets.archivedAt)),
    );
  if (!wallet) throw new AppError(404, 'WALLET_NOT_FOUND', 'Wallet not found');
  if (wallet.currency !== goal.currency)
    throw new AppError(409, 'CURRENCY_MISMATCH', 'Wallet currency does not match the goal');

  const result = await db
    .insert(savingsContributions)
    .values({
      id: newId('ctb'),
      userId,
      goalId,
      walletId: input.walletId,
      amountMinor: input.amountMinor,
      currency: goal.currency,
      localDate: date,
      clientId: input.clientId,
      createdAt: now,
    })
    .onConflictDoNothing({ target: [savingsContributions.userId, savingsContributions.clientId] });
  return { goal: await getGoal(db, userId, goalId), created: result.meta.changes === 1 };
}
