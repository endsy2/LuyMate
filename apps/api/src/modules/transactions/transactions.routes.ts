import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { requireAuth } from '../../lib/auth';
import { isIsoDate } from '../../lib/dates';
import { AppError } from '../../lib/errors';
import { CURRENCIES } from '../../lib/money';
import {
  createTransaction,
  deleteTransaction,
  listTransactions,
  updateTransaction,
} from './manual-transactions.service';

const isoDate = z.string().refine(isIsoDate, 'Expected YYYY-MM-DD');
/** System key (e.g. "food") or one of the caller's custom keys ("c_…"); resolved per user. */
const categoryKey = z.string().regex(/^[a-z0-9_]{1,40}$/);
const fields = {
  walletId: z.string().min(1).max(64),
  type: z.enum(['expense', 'income']),
  /** Integer minor units: USD cents, whole riel. */
  amountMinor: z.int().positive(),
  currency: z.enum(CURRENCIES),
  categoryKey,
  localDate: isoDate,
  note: z
    .string()
    .trim()
    .max(200)
    .transform((s) => s || null)
    .nullable(),
};

const itemSchema = z.object({
  id: z.string(),
  clientId: z.string().nullable(),
  walletId: z.string(),
  type: z.enum(['expense', 'income']),
  amountMinor: z.int(),
  currency: z.enum(CURRENCIES),
  categoryKey: z.string().nullable(),
  localDate: z.string(),
  note: z.string().nullable(),
  source: z.enum(['manual', 'assistant', 'voice', 'receipt']),
  createdAt: z.int(),
  updatedAt: z.int().nullable(),
});

const errorSchema = z.object({ error: z.object({ code: z.string(), message: z.string() }) });
const err = (description: string) => ({
  content: { 'application/json': { schema: errorSchema } },
  description,
});
const json = <T extends z.ZodType>(schema: T, description: string) => ({
  content: { 'application/json': { schema } },
  description,
});
const security = [{ bearerAuth: [] }];
const idParam = z.object({ id: z.string().min(1).max(64) });

const listRoute = createRoute({
  method: 'get',
  path: '/',
  tags: ['transactions'],
  security,
  summary: "List the caller's transactions, newest first, with cursor pagination",
  request: {
    query: z.object({
      from: isoDate.optional(),
      to: isoDate.optional(),
      walletId: z.string().min(1).max(64).optional(),
      categoryKey: categoryKey.optional(),
      cursor: z.string().min(1).max(200).optional(),
      limit: z.coerce.number().int().min(1).max(100).default(50),
    }),
  },
  responses: {
    200: json(
      z.object({ items: z.array(itemSchema), nextCursor: z.string().nullable() }),
      'One page',
    ),
    400: err('Invalid query or cursor'),
    401: err('Not authenticated'),
  },
});

const createRouteDef = createRoute({
  method: 'post',
  path: '/',
  tags: ['transactions'],
  security,
  summary: 'Create a manual transaction (idempotent on clientId)',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({
            clientId: z.uuid(),
            ...fields,
            note: fields.note.optional().default(null),
          }),
        },
      },
    },
  },
  responses: {
    201: json(itemSchema, 'Created'),
    200: json(itemSchema, 'Already created with this clientId (replay)'),
    400: err('Invalid request'),
    401: err('Not authenticated'),
    404: err('Wallet not found, or the transaction for this clientId was deleted'),
    409: err('Currency does not match the wallet'),
  },
});

const updateRoute = createRoute({
  method: 'patch',
  path: '/{id}',
  tags: ['transactions'],
  security,
  summary: 'Edit a transaction (any subset of fields)',
  request: {
    params: idParam,
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z
            .object(fields)
            .partial()
            .refine((p) => Object.keys(p).length > 0, 'At least one field is required'),
        },
      },
    },
  },
  responses: {
    200: json(itemSchema, 'Updated'),
    400: err('Invalid request'),
    401: err('Not authenticated'),
    404: err('Transaction or wallet not found'),
    409: err('Currency does not match the wallet, or the transaction changed meanwhile'),
  },
});

const deleteRoute = createRoute({
  method: 'delete',
  path: '/{id}',
  tags: ['transactions'],
  security,
  summary: 'Soft-delete a transaction',
  request: { params: idParam },
  responses: {
    204: { description: 'Deleted' },
    401: err('Not authenticated'),
    404: err('Transaction not found'),
  },
});

export function transactionsRoutes(opts: { now: () => number }) {
  const app = new OpenAPIHono<AppEnv>({
    defaultHook: (result) => {
      if (!result.success) {
        const fields = [
          ...new Set(result.error.issues.map((i) => i.path.join('.') || '(body)')),
        ].join(', ');
        throw new AppError(400, 'VALIDATION_ERROR', `Invalid fields: ${fields}`);
      }
    },
  });
  app.use('*', requireAuth);

  return app
    .openapi(listRoute, async (c) =>
      c.json(await listTransactions(createDb(c.env.DB), c.var.userId, c.req.valid('query')), 200),
    )
    .openapi(createRouteDef, async (c) => {
      const { item, created } = await createTransaction(
        createDb(c.env.DB),
        c.var.userId,
        c.req.valid('json'),
        opts.now(),
      );
      return created ? c.json(item, 201) : c.json(item, 200);
    })
    .openapi(updateRoute, async (c) => {
      const item = await updateTransaction(
        createDb(c.env.DB),
        c.var.userId,
        c.req.valid('param').id,
        c.req.valid('json'),
        opts.now(),
      );
      return c.json(item, 200);
    })
    .openapi(deleteRoute, async (c) => {
      await deleteTransaction(
        createDb(c.env.DB),
        c.var.userId,
        c.req.valid('param').id,
        opts.now(),
      );
      return c.body(null, 204);
    });
}
