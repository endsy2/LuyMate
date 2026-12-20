import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import type { AppEnv } from '../../env';

const healthSchema = z.object({
  status: z.enum(['ok', 'degraded']),
  service: z.literal('luymate-api'),
  environment: z.string(),
  database: z.enum(['ok', 'error']),
  ai: z.object({ enabled: z.boolean(), provider: z.enum(['mock', 'gemini']), tts: z.boolean() }),
  time: z.string(),
});

const route = createRoute({
  method: 'get',
  path: '/health',
  tags: ['system'],
  summary: 'Liveness and dependency check',
  responses: {
    200: {
      content: { 'application/json': { schema: healthSchema } },
      description: 'Service is up',
    },
    503: {
      content: { 'application/json': { schema: healthSchema } },
      description: 'A dependency is failing',
    },
  },
});

export const healthRoutes = new OpenAPIHono<AppEnv>().openapi(route, async (c) => {
  const cfg = c.var.config;
  let database: 'ok' | 'error' = 'ok';
  try {
    await c.env.DB.prepare('select 1').first();
  } catch {
    database = 'error';
  }
  const body = {
    status: database === 'ok' ? ('ok' as const) : ('degraded' as const),
    service: 'luymate-api' as const,
    environment: cfg.APP_ENV,
    database,
    ai: { enabled: cfg.AI_ENABLED, provider: cfg.AI_PROVIDER, tts: cfg.TTS_ENABLED },
    time: new Date().toISOString(),
  };
  return database === 'ok' ? c.json(body, 200) : c.json(body, 503);
});
