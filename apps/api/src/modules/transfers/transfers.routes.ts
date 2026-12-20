import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { requireAuth } from '../../lib/auth';
import { isIsoDate, localDate } from '../../lib/dates';
import { CURRENCIES } from '../../lib/money';
import { err, json, security, validationHook } from '../../lib/openapi';
import { createTransfer, deleteTransfer, listTransfers } from './transfers.service';

const itemSchema = z.object({
  id: z.string(),
  clientId: z.string().nullable(),
  fromWalletId: z.string(),
  toWalletId: z.string(),
  amountMinor: z.int(),
  currency: z.enum(CURRENCIES),
  localDate: z.string(),
  note: z.string().nullable(),
  createdAt: z.int(),
});

const listRoute = createRoute({
  method: 'get',
  path: '/',
  tags: ['transfers'],
  security,
  summary: "The caller's transfers between own wallets, newest first",
  request: {
    query: z.object({ limit: z.coerce.number().int().min(1).max(100).default(50) }),
  },
  responses: {
    200: json(z.object({ items: z.array(itemSchema) }), 'Transfers'),
    400: err('Invalid query'),
    401: err('Not authenticated'),
  },
});

const createRouteDef = createRoute({
  method: 'post',
  path: '/',
  tags: ['transfers'],
  security,
  summary: 'Move money between two own wallets of the same currency (idempotent on clientId)',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({
            clientId: z.uuid(),
            fromWalletId: z.string().min(1).max(64),
            toWalletId: z.string().min(1).max(64),
            /** Integer minor units of `currency`, which must be both wallets' currency. */
            amountMinor: z.int().positive(),
            currency: z.enum(CURRENCIES),
            localDate: z.string().refine(isIsoDate, 'Expected YYYY-MM-DD').optional(),
            note: z
              .string()
              .trim()
              .max(200)
              .transform((s) => s || null)
              .nullable()
              .default(null),
          }),
        },
      },
    },
  },
  responses: {
    201: json(itemSchema, 'Created'),
    200: json(itemSchema, 'Already created with this clientId (replay)'),
    400: err('Invalid request, same wallet, amount too large or future date'),
    401: err('Not authenticated'),
    404: err('Wallet not found (missing, archived or another user’s)'),
    409: err('Wallets are in different currencies (no conversion)'),
  },
});

const deleteRoute = createRoute({
  method: 'delete',
  path: '/{id}',
  tags: ['transfers'],
  security,
  summary: 'Delete a transfer (both wallet balances revert)',
  request: { params: z.object({ id: z.string().min(1).max(64) }) },
  responses: {
    204: { description: 'Deleted' },
    401: err('Not authenticated'),
    404: err('Transfer not found'),
  },
});

export function transfersRoutes(opts: { now: () => number }) {
  const app = new OpenAPIHono<AppEnv>({ defaultHook: validationHook });
  app.use('*', requireAuth);
  return app
    .openapi(listRoute, async (c) =>
      c.json(
        await listTransfers(createDb(c.env.DB), c.var.userId, c.req.valid('query').limit),
        200,
      ),
    )
    .openapi(createRouteDef, async (c) => {
      const body = c.req.valid('json');
      const now = opts.now();
      const { item, created } = await createTransfer(
        createDb(c.env.DB),
        c.var.userId,
        { ...body, localDate: body.localDate ?? localDate(now) },
        now,
      );
      return created ? c.json(item, 201) : c.json(item, 200);
    })
    .openapi(deleteRoute, async (c) => {
      await deleteTransfer(createDb(c.env.DB), c.var.userId, c.req.valid('param').id, opts.now());
      return c.body(null, 204);
    });
}
