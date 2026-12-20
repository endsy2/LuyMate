import { z } from 'zod';
import { listBudgets } from '../../modules/budgets/budgets.service';
import type { ToolContext } from './registry';

export const getBudgetStatusParams = z.object({
  categoryKey: z.string().max(40).nullable(),
});

/** Read-only: this month's budgets (optionally one category) with spent/remaining per currency. */
export async function getBudgetStatusTool(
  ctx: ToolContext,
  params: z.infer<typeof getBudgetStatusParams>,
) {
  const month = ctx.today.slice(0, 7);
  const budgets = await listBudgets(ctx.db, ctx.userId, month, {
    categoryKey: params.categoryKey ?? undefined,
  });
  return { month, categoryKey: params.categoryKey, budgets };
}
