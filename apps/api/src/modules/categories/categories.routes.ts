import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { requireAuth } from '../../lib/auth';
import { err, json, security, validationHook } from '../../lib/openapi';
import { createCategory, listCategories, renameCategory } from './categories.service';

const name = z.string().trim().min(1).max(40);
const categorySchema = z.object({
  key: z.string(),
  kind: z.enum(['expense', 'income']),
  nameKm: z.string(),
  nameEn: z.string(),
  system: z.boolean(),
});

const listRoute = createRoute({
  method: 'get',
  path: '/',
  tags: ['categories'],
  security,
  summary: "System categories plus the caller's custom categories",
  responses: {
    200: json(z.object({ categories: z.array(categorySchema) }), 'Categories'),
    401: err('Not authenticated'),
  },
});

const createRouteDef = createRoute({
  method: 'post',
  path: '/',
  tags: ['categories'],
  security,
  summary: 'Create a custom category (key derived from nameEn, unique per user)',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({ kind: z.enum(['expense', 'income']), nameKm: name, nameEn: name }),
        },
      },
    },
  },
  responses: {
    201: json(categorySchema, 'Created'),
    400: err('Invalid request'),
    401: err('Not authenticated'),
    409: err('A category with this key already exists for the caller'),
  },
});

const renameRoute = createRoute({
  method: 'patch',
  path: '/{key}',
  tags: ['categories'],
  security,
  summary: 'Rename a custom category (system categories are read-only)',
  request: {
    params: z.object({ key: z.string().min(1).max(40) }),
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z
            .object({ nameKm: name, nameEn: name })
            .partial()
            .strict()
            .refine((p) => Object.keys(p).length > 0, 'At least one field is required'),
        },
      },
    },
  },
  responses: {
    200: json(categorySchema, 'Renamed'),
    400: err('Invalid request'),
    401: err('Not authenticated'),
    403: err('System categories cannot be renamed'),
    404: err('Category not found'),
  },
});

export function categoriesRoutes(opts: { now: () => number }) {
  const app = new OpenAPIHono<AppEnv>({ defaultHook: validationHook });
  app.use('*', requireAuth);
  return app
    .openapi(listRoute, async (c) =>
      c.json({ categories: await listCategories(createDb(c.env.DB), c.var.userId) }, 200),
    )
    .openapi(createRouteDef, async (c) =>
      c.json(
        await createCategory(createDb(c.env.DB), c.var.userId, c.req.valid('json'), opts.now()),
        201,
      ),
    )
    .openapi(renameRoute, async (c) =>
      c.json(
        await renameCategory(
          createDb(c.env.DB),
          c.var.userId,
          c.req.valid('param').key,
          c.req.valid('json'),
        ),
        200,
      ),
    );
}
