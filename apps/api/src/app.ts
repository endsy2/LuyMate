import { OpenAPIHono } from '@hono/zod-openapi';
import { swaggerUI } from '@hono/swagger-ui';
import { bodyLimit } from 'hono/body-limit';
import { cors } from 'hono/cors';
import { HTTPException } from 'hono/http-exception';
import { requestId } from 'hono/request-id';
import { secureHeaders } from 'hono/secure-headers';
import { createAiProvider } from './ai/config/ai.config';
import { loadConfig, type AppEnv } from './env';
import { AppError, errorBody } from './lib/errors';
import { rateLimit } from './lib/rate-limit';
import { analyticsRoutes } from './modules/analytics/analytics.routes';
import { assistantRoutes, type AssistantRouteOptions } from './modules/assistant/assistant.routes';
import { authRoutes } from './modules/auth/auth.routes';
import { budgetsRoutes } from './modules/budgets/budgets.routes';
import { categoriesRoutes } from './modules/categories/categories.routes';
import { healthRoutes } from './modules/health/health.routes';
import { receiptFileRoutes, receiptsRoutes } from './modules/receipts/receipts.routes';
import { savingsRoutes } from './modules/savings/savings.routes';
import { transactionsRoutes } from './modules/transactions/transactions.routes';
import { transfersRoutes } from './modules/transfers/transfers.routes';
import { usersRoutes } from './modules/users/users.routes';
import { walletsRoutes } from './modules/wallets/wallets.routes';

export function createApp(overrides: Partial<AssistantRouteOptions> = {}) {
  const app = new OpenAPIHono<AppEnv>();

  app.use('*', requestId(), secureHeaders());
  app.use('*', async (c, next) => {
    c.set('config', loadConfig(c.env));
    await next();
  });
  // Closed by default: CORS headers only for origins listed in CORS_ALLOWED_ORIGINS.
  app.use('*', async (c, next) => {
    const origins = c.var.config.CORS_ALLOWED_ORIGINS;
    if (origins.length === 0) return next();
    return cors({
      origin: (origin) => (origins.includes(origin) ? origin : null),
      allowMethods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'],
      allowHeaders: ['authorization', 'content-type'],
      maxAge: 600,
    })(c, next);
  });
  app.use('/api/v1/*', rateLimit({ now: overrides.now ?? Date.now }));
  // JSON bodies are small; voice and receipt uploads have their own (larger) limits.
  const jsonLimit = bodyLimit({
    maxSize: 64 * 1024,
    onError: () => {
      throw new AppError(413, 'PAYLOAD_TOO_LARGE', 'Request body is too large');
    },
  });
  app.use('/api/v1/*', (c, next) =>
    c.req.path === '/api/v1/assistant/voice' || c.req.path === '/api/v1/assistant/receipt'
      ? next()
      : jsonLimit(c, next),
  );

  app.onError((err, c) => {
    if (err instanceof AppError) return c.json(errorBody(err.code, err.message), err.status);
    // Thrown by Hono itself, e.g. for a body that is not valid JSON.
    if (err instanceof HTTPException && err.status < 500)
      return c.json(errorBody('VALIDATION_ERROR', 'Malformed request'), err.status);
    // Do not echo internal errors (they may contain request data).
    // Never log err.message: database errors embed SQL parameters (amounts, ids).
    console.error(
      JSON.stringify({
        event: 'unhandled_error',
        requestId: c.var.requestId,
        name: err.name,
        cause: (err.cause as Error | undefined)?.name,
      }),
    );
    const configError = err.message.startsWith('Invalid configuration');
    return c.json(
      errorBody(configError ? 'CONFIG_INVALID' : 'INTERNAL_ERROR', 'Internal server error'),
      500,
    );
  });
  app.notFound((c) => c.json(errorBody('NOT_FOUND', 'Route not found'), 404));

  app.route('/', healthRoutes);
  app.route('/api/v1/auth', authRoutes({ now: overrides.now ?? Date.now }));
  app.route(
    '/api/v1/assistant',
    assistantRoutes({
      provider: overrides.provider ?? createAiProvider,
      now: overrides.now ?? Date.now,
    }),
  );

  app.route('/api/v1/transactions', transactionsRoutes({ now: overrides.now ?? Date.now }));
  app.route('/api/v1/analytics', analyticsRoutes({ now: overrides.now ?? Date.now }));
  app.route('/api/v1/categories', categoriesRoutes({ now: overrides.now ?? Date.now }));
  app.route('/api/v1/wallets', walletsRoutes({ now: overrides.now ?? Date.now }));
  app.route('/api/v1/users', usersRoutes({ now: overrides.now ?? Date.now }));
  app.route('/api/v1/budgets', budgetsRoutes({ now: overrides.now ?? Date.now }));
  app.route('/api/v1/transfers', transfersRoutes({ now: overrides.now ?? Date.now }));
  app.route('/api/v1/savings-goals', savingsRoutes({ now: overrides.now ?? Date.now }));
  app.route('/api/v1/receipts', receiptsRoutes());
  app.route('/api/v1/receipt-files', receiptFileRoutes());

  app.openAPIRegistry.registerComponent('securitySchemes', 'bearerAuth', {
    type: 'http',
    scheme: 'bearer',
    bearerFormat: 'JWT',
  });
  app.doc31('/openapi.json', {
    openapi: '3.1.0',
    info: { title: 'LuyMate API', version: '0.1.0' },
  });
  app.get('/docs', swaggerUI({ url: '/openapi.json' }));
  return app;
}
