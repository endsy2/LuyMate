import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { requireAuth } from '../../lib/auth';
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
      return c.body(image.body, 200, {
        'content-type': image.mime,
        'content-length': String(image.size),
        'cache-control': 'private, no-store',
      }) as never;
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
