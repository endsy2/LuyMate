import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { sign, verify } from 'hono/jwt';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { requireAuth } from '../../lib/auth';
import { AppError } from '../../lib/errors';
import { err, security, validationHook } from '../../lib/openapi';
import { deleteReceipt, getReceiptImage } from './receipts.service';

const idParam = z.object({ id: z.string().min(1).max(64) });

const getRoute = createRoute({
  method: 'get',
  path: '/{id}',
  tags: ['receipts'],
  security,
  summary: "Download one of the caller's stored receipt images",
  request: { params: idParam },
  responses: {
    200: {
      content: {
        'image/jpeg': { schema: z.string().openapi({ format: 'binary' }) },
        'image/png': { schema: z.string().openapi({ format: 'binary' }) },
        'image/webp': { schema: z.string().openapi({ format: 'binary' }) },
      },
      description: 'Image bytes',
    },
    401: err('Not authenticated'),
    404: err('Receipt not found'),
  },
});

const deleteRoute = createRoute({
  method: 'delete',
  path: '/{id}',
  tags: ['receipts'],
  security,
  summary: 'Delete a stored receipt image (R2 object and record)',
  request: { params: idParam },
  responses: {
    204: { description: 'Deleted' },
    401: err('Not authenticated'),
    404: err('Receipt not found'),
  },
});

/** Signed links live 5 minutes and open one receipt of one user. */
const LINK_SECONDS = 300;

const linkRoute = createRoute({
  method: 'post',
  path: '/{id}/link',
  tags: ['receipts'],
  security,
  summary: "Create a short-lived signed link to one of the caller's receipt images",
  request: { params: idParam },
  responses: {
    200: {
      content: {
        'application/json': {
          schema: z.object({ url: z.string(), expiresAt: z.number().int() }),
        },
      },
      description: 'Signed link, valid for 5 minutes',
    },
    401: err('Not authenticated'),
    404: err('Receipt not found'),
  },
});

const fileRoute = createRoute({
  method: 'get',
  path: '/{id}',
  tags: ['receipts'],
  summary: 'Download a receipt image with a signed link (no bearer token)',
  request: { params: idParam, query: z.object({ token: z.string().min(1).max(2048) }) },
  responses: {
    200: getRoute.responses[200],
    401: err('Invalid or expired link'),
    404: err('Receipt not found'),
  },
});

const imageResponse = (image: Awaited<ReturnType<typeof getReceiptImage>>) =>
  new Response(image.body, {
    headers: {
      'content-type': image.mime,
      'content-length': String(image.size),
      'cache-control': 'private, no-store',
    },
  });

/** Mounted without bearer auth: the signed token in the query is the only credential. */
export function receiptFileRoutes() {
  const app = new OpenAPIHono<AppEnv>({ defaultHook: validationHook });
  return app.openapi(fileRoute, async (c) => {
    const { id } = c.req.valid('param');
    let payload: Awaited<ReturnType<typeof verify>>;
    try {
      payload = await verify(c.req.valid('query').token, c.var.config.JWT_SECRET, 'HS256');
    } catch {
      throw new AppError(401, 'UNAUTHENTICATED', 'Invalid or expired link');
    }
    if (
      payload.typ !== 'receipt' ||
      payload.rid !== id ||
      typeof payload.sub !== 'string' ||
      typeof payload.exp !== 'number'
    )
      throw new AppError(401, 'UNAUTHENTICATED', 'Invalid or expired link');
    const image = await getReceiptImage(createDb(c.env.DB), c.env.RECEIPTS, payload.sub, id);
    return imageResponse(image) as never;
  });
}

export function receiptsRoutes() {
  const app = new OpenAPIHono<AppEnv>({ defaultHook: validationHook });
  app.use('*', requireAuth);
  return app
    .openapi(getRoute, async (c) => {
      const image = await getReceiptImage(
        createDb(c.env.DB),
        c.env.RECEIPTS,
        c.var.userId,
        c.req.valid('param').id,
      );
      return imageResponse(image) as never;
    })
    .openapi(linkRoute, async (c) => {
      const { id } = c.req.valid('param');
      // 404 for receipts that are not the caller's, before anything is signed.
      await getReceiptImage(createDb(c.env.DB), c.env.RECEIPTS, c.var.userId, id);
      const expiresAt = Math.floor(Date.now() / 1000) + LINK_SECONDS;
      const token = await sign(
        { sub: c.var.userId, rid: id, typ: 'receipt', exp: expiresAt },
        c.var.config.JWT_SECRET,
        'HS256',
      );
      return c.json(
        { url: `/api/v1/receipt-files/${id}?token=${encodeURIComponent(token)}`, expiresAt },
        200,
      );
    })
    .openapi(deleteRoute, async (c) => {
      await deleteReceipt(
        createDb(c.env.DB),
        c.env.RECEIPTS,
        c.var.userId,
        c.req.valid('param').id,
      );
      return c.body(null, 204);
    });
}
