import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { requireAuth } from '../../lib/auth';
import { isMonth, localDate } from '../../lib/dates';
import { CURRENCIES } from '../../lib/money';
import { err, json, security, validationHook } from '../../lib/openapi';
import { deleteBudget, listBudgets, upsertBudget } from './budgets.service';

const month = z.string().refine(isMonth, 'Expected YYYY-MM');
const budgetSchema = z.object({
  id: z.string(),
  categoryKey: z.string(),
  nameKm: z.string(),
  nameEn: z.string(),
  currency: z.enum(CURRENCIES),
  month: z.string(),
  limitMinor: z.int(),
  spentMinor: z.int(),
  remainingMinor: z.int(),
});

const listRoute = createRoute({
  method: 'get',
  path: '/',
  tags: ['budgets'],
  security,
  summary: 'Budgets of a month with spent and remaining per currency (default: this month)',
  request: { query: z.object({ month: month.optional() }) },
  responses: {
    200: json(z.object({ month: z.string(), budgets: z.array(budgetSchema) }), 'Budgets'),
    400: err('Invalid month'),
    401: err('Not authenticated'),
  },
});

const putRoute = createRoute({
  method: 'put',
  path: '/',
  tags: ['budgets'],
  security,
  summary: 'Set the monthly limit for an expense category and currency (create or replace)',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({
            categoryKey: z.string().regex(/^[a-z0-9_]{1,40}$/),
            currency: z.enum(CURRENCIES),
            month,
            /** Integer minor units of `currency`. */
            limitMinor: z.int().positive(),
          }),
        },
      },
    },
  },
  responses: {
    200: json(budgetSchema, 'Budget with current status'),
    400: err('Invalid request, unknown or income category'),
    401: err('Not authenticated'),
  },
});

const deleteRoute = createRoute({
  method: 'delete',
  path: '/{id}',
  tags: ['budgets'],
  security,
  summary: 'Delete a budget',
  request: { params: z.object({ id: z.string().min(1).max(64) }) },
  responses: {
    204: { description: 'Deleted' },
    401: err('Not authenticated'),
    404: err('Budget not found'),
  },
});

export function budgetsRoutes(opts: { now: () => number }) {
  const app = new OpenAPIHono<AppEnv>({ defaultHook: validationHook });
  app.use('*', requireAuth);
  return app
    .openapi(listRoute, async (c) => {
      const m = c.req.valid('query').month ?? localDate(opts.now()).slice(0, 7);
      return c.json(
        { month: m, budgets: await listBudgets(createDb(c.env.DB), c.var.userId, m) },
        200,
      );
    })
    .openapi(putRoute, async (c) =>
      c.json(
        await upsertBudget(createDb(c.env.DB), c.var.userId, c.req.valid('json'), opts.now()),
        200,
      ),
    )
    .openapi(deleteRoute, async (c) => {
      await deleteBudget(createDb(c.env.DB), c.var.userId, c.req.valid('param').id);
      return c.body(null, 204);
    });
}
