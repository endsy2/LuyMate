import { z } from 'zod';
import { periodRange } from '../../lib/dates';
import { recentTransactions } from '../../modules/transactions/transactions.repository';
import { PERIODS } from '../schemas/intent.schema';
import type { ToolContext } from './registry';

export const getExpensesParams = z.object({
  period: z.enum(PERIODS),
  limit: z.int().min(1).max(50),
});

/** Read-only transaction history for the authenticated user. */
export async function getExpensesTool(ctx: ToolContext, params: z.infer<typeof getExpensesParams>) {
  const { from, to } = periodRange(params.period, ctx.today);
  const items = await recentTransactions(ctx.db, ctx.userId, from, to, params.limit);
  return { period: params.period, from, to, items };
}
