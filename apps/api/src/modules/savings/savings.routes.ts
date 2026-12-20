import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { requireAuth } from '../../lib/auth';
import { isIsoDate } from '../../lib/dates';
import { CURRENCIES } from '../../lib/money';
import { err, json, security, validationHook } from '../../lib/openapi';
import { contribute, createGoal, listGoals } from './savings.service';

const isoDate = z.string().refine(isIsoDate, 'Expected YYYY-MM-DD');
const goalSchema = z.object({
  id: z.string(),
  name: z.string(),
  currency: z.enum(CURRENCIES),
  targetMinor: z.int(),
  /** Sum of contributions, minor units of the goal's currency. */
  savedMinor: z.int(),
  /** max(0, target − saved). */
  remainingMinor: z.int(),
  targetDate: z.string().nullable(),
  createdAt: z.int(),
});

const listRoute = createRoute({
  method: 'get',
  path: '/',
  tags: ['savings'],
  security,
  summary: "The caller's savings goals with progress",
  responses: {
    200: json(z.object({ goals: z.array(goalSchema) }), 'Goals'),
    401: err('Not authenticated'),
  },
});

const createRouteDef = createRoute({
  method: 'post',
  path: '/',
  tags: ['savings'],
  security,
  summary: 'Create a savings goal',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({
            name: z.string().trim().min(1).max(60),
            currency: z.enum(CURRENCIES),
            targetMinor: z.int().positive(),
            targetDate: isoDate.nullable().default(null),
          }),
        },
      },
    },
  },
  responses: {
    201: json(goalSchema, 'Created'),
    400: err('Invalid request'),
    401: err('Not authenticated'),
  },
});

const contributeRoute = createRoute({
  method: 'post',
  path: '/{id}/contributions',
  tags: ['savings'],
  security,
  summary: 'Add money to a goal from a wallet of the same currency (idempotent on clientId)',
  request: {
    params: z.object({ id: z.string().min(1).max(64) }),
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({
            clientId: z.uuid(),
            walletId: z.string().min(1).max(64),
            amountMinor: z.int().positive(),
            localDate: isoDate.optional(),
          }),
        },
      },
    },
  },
  responses: {
    201: json(goalSchema, 'Contribution added; goal with new progress'),
    200: json(goalSchema, 'Already added with this clientId (replay)'),
    400: err('Invalid request'),
    401: err('Not authenticated'),
    404: err('Goal or wallet not found'),
    409: err('Wallet currency does not match the goal'),
  },
});

export function savingsRoutes(opts: { now: () => number }) {
  const app = new OpenAPIHono<AppEnv>({ defaultHook: validationHook });
  app.use('*', requireAuth);
  return app
    .openapi(listRoute, async (c) =>
      c.json({ goals: await listGoals(createDb(c.env.DB), c.var.userId) }, 200),
    )
    .openapi(createRouteDef, async (c) =>
      c.json(
        await createGoal(createDb(c.env.DB), c.var.userId, c.req.valid('json'), opts.now()),
        201,
      ),
    )
    .openapi(contributeRoute, async (c) => {
      const { goal, created } = await contribute(
        createDb(c.env.DB),
        c.var.userId,
        c.req.valid('param').id,
        c.req.valid('json'),
        opts.now(),
      );
      return created ? c.json(goal, 201) : c.json(goal, 200);
    });
}
