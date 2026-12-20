import { z } from 'zod';
import { periodRange, type Period } from '../../lib/dates';
import { summarizePeriod } from '../../modules/transactions/transactions.service';
import { walletBalances } from '../../modules/wallets/wallets.repository';
import { PERIODS } from '../schemas/intent.schema';
import type { ToolContext } from './registry';

export const getSummaryParams = z.object({
  period: z.enum(PERIODS),
  compareTo: z.enum(PERIODS).nullable(),
});

/** Read-only totals for the authenticated user. All arithmetic happens in SQL / money.ts. */
export async function getSummaryTool(ctx: ToolContext, params: z.infer<typeof getSummaryParams>) {
  const run = async (period: Period) => {
    const { from, to } = periodRange(period, ctx.today);
    return { period, ...(await summarizePeriod(ctx.db, ctx.userId, from, to)) };
  };
  const current = await run(params.period);
  const comparison = params.compareTo ? await run(params.compareTo) : null;
  return { current, comparison };
}

export async function getBalanceTool(ctx: ToolContext) {
  return { wallets: await walletBalances(ctx.db, ctx.userId) };
}
