import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { requireAuth, requireToken } from '../../lib/auth';
import { err, json, security, validationHook } from '../../lib/openapi';
import { deleteAccount, exportUserData, getProfile, updateProfile } from './users.service';

const profileSchema = z.object({
  id: z.string(),
  displayName: z.string().nullable(),
  locale: z.enum(['km', 'en']),
});

const getRoute = createRoute({
  method: 'get',
  path: '/me',
  tags: ['users'],
  security,
  middleware: [requireAuth] as const,
  summary: "The caller's profile",
  responses: {
    200: json(profileSchema, 'Profile'),
    401: err('Not authenticated'),
    404: err('Account deleted'),
  },
});

const patchRoute = createRoute({
  method: 'patch',
  path: '/me',
  tags: ['users'],
  security,
  middleware: [requireAuth] as const,
  summary: 'Update display name and/or language',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z
            .object({
              /** Blank or null clears the name. */
              displayName: z
                .string()
                .trim()
                .max(50)
                .transform((s) => s || null)
                .nullable(),
              locale: z.enum(['km', 'en']),
            })
            .partial()
            .strict()
            .refine((p) => Object.keys(p).length > 0, 'At least one field is required'),
        },
      },
    },
  },
  responses: {
    200: json(profileSchema, 'Updated profile'),
    400: err('Invalid request'),
    401: err('Not authenticated'),
    404: err('Account deleted'),
  },
});

const exportRoute = createRoute({
  method: 'get',
  path: '/me/export',
  tags: ['users'],
  security,
  middleware: [requireAuth] as const,
  summary: 'Download all data stored about the caller (JSON)',
  responses: {
    200: json(z.record(z.string(), z.unknown()), 'Export of the caller’s data only'),
    401: err('Not authenticated'),
  },
});

const deleteRoute = createRoute({
  method: 'delete',
  path: '/me',
  tags: ['users'],
  security,
  // Token only (no account check), so a retry after a lost response still answers 202.
  middleware: [requireToken] as const,
  summary: 'Permanently delete the caller’s account and data (irreversible; needs confirm=DELETE)',
  request: { query: z.object({ confirm: z.literal('DELETE') }) },
  responses: {
    202: json(z.object({ deleted: z.literal(true) }), 'Deleted (also when already deleted)'),
    400: err('Missing confirm=DELETE'),
    401: err('Not authenticated'),
  },
});

export function usersRoutes(opts: { now: () => number }) {
  const app = new OpenAPIHono<AppEnv>({ defaultHook: validationHook });
  return app
    .openapi(getRoute, async (c) => c.json(await getProfile(createDb(c.env.DB), c.var.userId), 200))
    .openapi(patchRoute, async (c) =>
      c.json(await updateProfile(createDb(c.env.DB), c.var.userId, c.req.valid('json')), 200),
    )
    .openapi(exportRoute, async (c) => {
      const data = await exportUserData(createDb(c.env.DB), c.var.userId, opts.now());
      c.header('content-disposition', 'attachment; filename="luymate-export.json"');
      c.header('cache-control', 'private, no-store');
      return c.json(data, 200);
    })
    .openapi(deleteRoute, async (c) => {
      await deleteAccount(createDb(c.env.DB), c.env.RECEIPTS, c.var.userId);
      return c.json({ deleted: true as const }, 202);
    });
}
