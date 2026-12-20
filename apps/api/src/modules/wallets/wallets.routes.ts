import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { requireAuth } from '../../lib/auth';
import { CURRENCIES } from '../../lib/money';
import { err, json, security, validationHook } from '../../lib/openapi';
import { createWallet, deleteWallet, listWallets, updateWallet } from './wallets.service';

const name = z.string().trim().min(1).max(40);
const walletSchema = z.object({
  id: z.string(),
  name: z.string(),
  currency: z.enum(CURRENCIES),
  /** opening balance + income − expense, minor units of the wallet's own currency. */
  balanceMinor: z.int(),
  archived: z.boolean(),
});
const idParam = z.object({ id: z.string().min(1).max(64) });

const listRoute = createRoute({
  method: 'get',
  path: '/',
  tags: ['wallets'],
  security,
  summary: "The caller's wallets (archived ones flagged) with balances",
  responses: {
    200: json(z.object({ wallets: z.array(walletSchema) }), 'Wallets'),
    401: err('Not authenticated'),
  },
});

const createRouteDef = createRoute({
  method: 'post',
  path: '/',
  tags: ['wallets'],
  security,
  summary: 'Create a wallet (currency is fixed for its lifetime)',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({
            name,
            currency: z.enum(CURRENCIES),
            openingBalanceMinor: z.int().min(0).default(0),
          }),
        },
      },
    },
  },
  responses: {
    201: json(walletSchema, 'Created'),
    400: err('Invalid request'),
    401: err('Not authenticated'),
  },
});

const updateRoute = createRoute({
  method: 'patch',
  path: '/{id}',
  tags: ['wallets'],
  security,
  summary: 'Rename, archive or restore a wallet (currency is immutable)',
  request: {
    params: idParam,
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z
            .object({ name, archived: z.boolean() })
            .partial()
            .strict()
            .refine((p) => Object.keys(p).length > 0, 'At least one field is required'),
        },
      },
    },
  },
  responses: {
    200: json(walletSchema, 'Updated'),
    400: err('Invalid request (e.g. trying to change currency)'),
    401: err('Not authenticated'),
    404: err('Wallet not found'),
  },
});

const deleteRoute = createRoute({
  method: 'delete',
  path: '/{id}',
  tags: ['wallets'],
  security,
  summary: 'Delete an unused wallet; a wallet with transactions is archived instead',
  request: { params: idParam },
  responses: {
    200: json(z.object({ deleted: z.boolean(), archived: z.boolean() }), 'Deleted or archived'),
    401: err('Not authenticated'),
    404: err('Wallet not found'),
  },
});

export function walletsRoutes(opts: { now: () => number }) {
  const app = new OpenAPIHono<AppEnv>({ defaultHook: validationHook });
  app.use('*', requireAuth);
  return app
    .openapi(listRoute, async (c) =>
      c.json({ wallets: await listWallets(createDb(c.env.DB), c.var.userId) }, 200),
    )
    .openapi(createRouteDef, async (c) =>
      c.json(
        await createWallet(createDb(c.env.DB), c.var.userId, c.req.valid('json'), opts.now()),
        201,
      ),
    )
    .openapi(updateRoute, async (c) =>
      c.json(
        await updateWallet(
          createDb(c.env.DB),
          c.var.userId,
          c.req.valid('param').id,
          c.req.valid('json'),
          opts.now(),
        ),
        200,
      ),
    )
    .openapi(deleteRoute, async (c) =>
      c.json(
        await deleteWallet(createDb(c.env.DB), c.var.userId, c.req.valid('param').id, opts.now()),
        200,
      ),
    );
}
