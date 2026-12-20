import { createMiddleware } from 'hono/factory';
import { verify } from 'hono/jwt';
import { users } from '../db/schema';
import { createDb } from '../db/client';
import { eq } from 'drizzle-orm';
import type { AppEnv } from '../env';
import { AppError } from './errors';

/**
 * Verifies `Authorization: Bearer <JWT>` (HS256, JWT_SECRET) and sets `userId`
 * from the `sub` claim. User identity never comes from request bodies or AI output.
 * Does not check that the account still exists: use `requireAuth` everywhere except account deletion.
 */
export const requireToken = createMiddleware<AppEnv>(async (c, next) => {
  const header = c.req.header('authorization') ?? '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : '';
  if (!token) throw new AppError(401, 'UNAUTHENTICATED', 'Missing bearer token');
  let payload: Awaited<ReturnType<typeof verify>>;
  try {
    payload = await verify(token, c.var.config.JWT_SECRET, 'HS256');
  } catch {
    throw new AppError(401, 'UNAUTHENTICATED', 'Invalid or expired token');
  }
  if (
    typeof payload.sub !== 'string' ||
    !payload.sub ||
    typeof payload.exp !== 'number' ||
    payload.typ !== 'access'
  ) {
    throw new AppError(401, 'UNAUTHENTICATED', 'Token must be an access token with sub and exp');
  }
  c.set('userId', payload.sub);
  await next();
});

/**
 * `requireToken` + the account must still exist, so access tokens issued before
 * DELETE /users/me stop working at once (they are stateless and live up to 1 h).
 */
export const requireAuth = createMiddleware<AppEnv>((c, next) =>
  requireToken(c, async () => {
    const [user] = await createDb(c.env.DB)
      .select({ id: users.id })
      .from(users)
      .where(eq(users.id, c.var.userId));
    if (!user) throw new AppError(401, 'UNAUTHENTICATED', 'Account no longer exists');
    await next();
  }),
);
