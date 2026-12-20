import type { Db } from '../../db/client';
import { getBudgetStatusParams, getBudgetStatusTool } from './get-budget-status.tool';
import { getExpensesParams, getExpensesTool } from './get-expenses.tool';
import { getBalanceTool, getSummaryParams, getSummaryTool } from './get-summary.tool';
import { prepareTransactionTool, prepareTransferTool } from './prepare-transaction.tool';

/** Context every tool receives. userId always comes from the verified JWT. */
export interface ToolContext {
  db: Db;
  userId: string;
  today: string;
  now: number;
}

/**
 * The complete set of application tools the assistant can trigger. The model only selects an
 * intent; the backend validates parameters with these schemas and runs the tool. No tool
 * accepts SQL, a user id, or free-form database access.
 */
export const TOOLS = {
  get_summary: {
    description:
      'Expense and income totals per currency for a period, optionally compared to another period.',
    params: getSummaryParams,
    run: getSummaryTool,
  },
  get_balance: {
    description: 'Current balance of each wallet.',
    params: null,
    run: getBalanceTool,
  },
  get_expenses: {
    description: 'Recent transactions in a period.',
    params: getExpensesParams,
    run: getExpensesTool,
  },
  get_budget_status: {
    description:
      "This month's budgets (optionally one category) with spent and remaining per currency.",
    params: getBudgetStatusParams,
    run: getBudgetStatusTool,
  },
  prepare_transaction: {
    description: 'Create a pending draft that the user must confirm before anything is saved.',
    params: null,
    run: prepareTransactionTool,
  },
  prepare_transfer: {
    description:
      "Create a pending transfer between two of the user's wallets of the same currency; the user must confirm.",
    params: null,
    run: prepareTransferTool,
  },
} as const;
