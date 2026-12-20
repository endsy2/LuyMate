import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { createDb } from '../../db/client';
import type { AppEnv } from '../../env';
import { AppError } from '../../lib/errors';
import { refreshSession, registerDevice } from './auth.service';

const errorSchema = z.object({ error: z.object({ code: z.string(), message: z.string() }) });
const err = (description: string) => ({
  content: { 'application/json': { schema: errorSchema } },
  description,
});
const tokenPair = z.object({
  accessToken: z.string(),
  refreshToken: z.string(),
  expiresIn: z.int().openapi({ description: 'Access token lifetime in seconds' }),
});
const registered = tokenPair.extend({ userId: z.string() });

const registerRoute = createRoute({
  method: 'post',
  path: '/register-device',
  tags: ['auth'],
  summary: 'Create (201) or resume (200) the account bound to this app install',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({
            deviceId: z.uuid().openapi({
              description: 'Random UUID generated once per install and kept in secure storage',
            }),
            locale: z.enum(['km', 'en']).default('km'),
          }),
        },
      },
    },
  },
  responses: {
    201: { content: { 'application/json': { schema: registered } }, description: 'New account' },
    200: {
      content: { 'application/json': { schema: registered } },
      description: 'Known device; earlier refresh tokens revoked',
    },
    400: err('Invalid request'),
    429: err('Too many registrations'),
  },
});

const refreshRoute = createRoute({
  method: 'post',
  path: '/refresh',
  tags: ['auth'],
  summary: 'Exchange a refresh token for a new token pair (rotation)',
  request: {
    body: {
      required: true,
      content: {
        'application/json': { schema: z.object({ refreshToken: z.string().min(20).max(200) }) },
      },
    },
  },
  responses: {
    200: { content: { 'application/json': { schema: tokenPair } }, description: 'New token pair' },
    400: err('Invalid request'),
    401: err('Invalid, expired or reused refresh token (reuse revokes the session)'),
  },
});

export function authRoutes(opts: { now: () => number }) {
  return new OpenAPIHono<AppEnv>({
    defaultHook: (result) => {
      if (!result.success) {
        const fields = [
          ...new Set(result.error.issues.map((i) => i.path.join('.') || '(body)')),
        ].join(', ');
        throw new AppError(400, 'VALIDATION_ERROR', `Invalid fields: ${fields}`);
      }
    },
  })
    .openapi(registerRoute, async (c) => {
      const body = c.req.valid('json');
      const { created, ...result } = await registerDevice(
        createDb(c.env.DB),
        c.var.config,
        {
          deviceId: body.deviceId,
          locale: body.locale,
          ip: c.req.header('cf-connecting-ip') ?? 'unknown',
        },
        opts.now(),
      );
      return created ? c.json(result, 201) : c.json(result, 200);
    })
    .openapi(refreshRoute, async (c) => {
      const { refreshToken } = c.req.valid('json');
      return c.json(
        await refreshSession(createDb(c.env.DB), c.var.config, refreshToken, opts.now()),
        200,
      );
    });
}
