import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { requireAuth } from '../../lib/auth';
import {
  COMPARE_DEFAULT,
  isIsoDate,
  isMonth,
  localDate,
  monthRange,
  periodRange,
  type Period,
} from '../../lib/dates';
import type { Currency } from '../../lib/money';
import { err, json, validationHook } from '../../lib/openapi';
import { summarizePeriod } from '../transactions/transactions.service';

const PERIODS = ['today', 'yesterday', 'this_week', 'this_month', 'last_month'] as const;

const perCurrency = z.object({ USD: z.number().int(), KHR: z.number().int() });

const dailySchema = z.object({
  date: z.string(),
  /** Minor units per currency (USD cents, whole riel). Never summed across currencies. */
  expense: perCurrency,
  income: perCurrency,
  count: z.number().int(),
});

const dailyRoute = createRoute({
  method: 'get',
  path: '/daily',
  tags: ['analytics'],
  summary: "A day's expense and income totals per currency (default: today in Asia/Phnom_Penh)",
  security: [{ bearerAuth: [] }],
  request: {
    query: z.object({
      date: z.string().refine(isIsoDate, 'Expected YYYY-MM-DD').optional(),
    }),
  },
  responses: {
    200: { content: { 'application/json': { schema: dailySchema } }, description: 'Daily totals' },
  },
});

const monthlySchema = z.object({
  month: z.string(),
  from: z.string(),
  to: z.string(),
  expense: perCurrency,
  income: perCurrency,
  count: z.number().int(),
  /** Expense per category and currency, largest first. One row per (category, currency): chart per currency. */
  byCategory: z.array(
    z.object({
      categoryKey: z.string(),
      nameKm: z.string(),
      nameEn: z.string(),
      currency: z.enum(['USD', 'KHR']),
      totalMinor: z.number().int(),
    }),
  ),
});

const monthlyRoute = createRoute({
  method: 'get',
  path: '/monthly',
  tags: ['analytics'],
  summary: "A month's totals and expense by category, per currency (default: this month)",
  security: [{ bearerAuth: [] }],
  request: {
    query: z.object({
      month: z.string().refine(isMonth, 'Expected YYYY-MM').optional(),
    }),
  },
  responses: {
    200: json(monthlySchema, 'Monthly totals'),
    400: err('Invalid month'),
    401: err('Not authenticated'),
  },
});

const periodTotals = z.object({
  period: z.enum(PERIODS),
  from: z.string(),
  to: z.string(),
  expense: perCurrency,
  income: perCurrency,
});

const compareRoute = createRoute({
  method: 'get',
  path: '/compare',
  tags: ['analytics'],
  summary: 'Totals for two periods and their per-currency difference (current − comparison)',
  security: [{ bearerAuth: [] }],
  request: {
    query: z.object({
      period: z.enum(PERIODS).default('this_month'),
      compareTo: z.enum(PERIODS).optional(),
    }),
  },
  responses: {
    200: json(
      z.object({
        current: periodTotals,
        comparison: periodTotals,
        difference: z.object({ expense: perCurrency, income: perCurrency }),
      }),
      'Comparison',
    ),
    400: err('Invalid period'),
    401: err('Not authenticated'),
  },
});

/** a − b per currency; never across currencies. */
const minus = (a: Record<Currency, number>, b: Record<Currency, number>) => ({
  USD: a.USD - b.USD,
  KHR: a.KHR - b.KHR,
});

export function analyticsRoutes(opts: { now: () => number }) {
  const app = new OpenAPIHono<AppEnv>({ defaultHook: validationHook });
  app.use('*', requireAuth);

  return app
    .openapi(dailyRoute, async (c) => {
      const date = c.req.valid('query').date ?? localDate(opts.now());
      const s = await summarizePeriod(createDb(c.env.DB), c.var.userId, date, date);
      return c.json({ date, expense: s.expense, income: s.income, count: s.transactionCount }, 200);
    })
    .openapi(monthlyRoute, async (c) => {
      const month = c.req.valid('query').month ?? localDate(opts.now()).slice(0, 7);
      const { from, to } = monthRange(month);
      const s = await summarizePeriod(createDb(c.env.DB), c.var.userId, from, to);
      return c.json(
        {
          month,
          from,
          to,
          expense: s.expense,
          income: s.income,
          count: s.transactionCount,
          byCategory: s.byCategory,
        },
        200,
      );
    })
    .openapi(compareRoute, async (c) => {
      const q = c.req.valid('query');
      const today = localDate(opts.now());
      const db = createDb(c.env.DB);
      const run = async (period: Period) => {
        const { from, to } = periodRange(period, today);
        const s = await summarizePeriod(db, c.var.userId, from, to);
        return { period, from, to, expense: s.expense, income: s.income };
      };
      const current = await run(q.period);
      const comparison = await run(q.compareTo ?? COMPARE_DEFAULT[q.period]);
      return c.json(
        {
          current,
          comparison,
          difference: {
            expense: minus(current.expense, comparison.expense),
            income: minus(current.income, comparison.income),
          },
        },
        200,
      );
    });
}
