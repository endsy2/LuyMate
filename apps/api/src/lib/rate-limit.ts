import { sql } from 'drizzle-orm';
import { createMiddleware } from 'hono/factory';
import { verify } from 'hono/jwt';
import { createDb } from '../db/client';
import { rateLimits } from '../db/schema';
import type { AppEnv } from '../env';
import { hmacSha256Hex, ipBucket } from './crypto';
import { AppError } from './errors';

const MINUTE_MS = 60_000;

/** Per user (valid access token) or per IP bucket; the raw IP is never stored. */
async function limitKey(c: Parameters<Parameters<typeof createMiddleware<AppEnv>>[0]>[0]) {
  const header = c.req.header('authorization') ?? '';
  if (header.startsWith('Bearer ')) {
    try {
      const payload = await verify(header.slice(7), c.var.config.JWT_SECRET, 'HS256');
      if (typeof payload.sub === 'string' && payload.sub && payload.typ === 'access')
        return `u:${payload.sub}`;
    } catch {
      // Invalid token: fall back to the IP key; requireAuth rejects it later.
    }
  }
  const ip = c.req.header('cf-connecting-ip') ?? 'unknown';
  return `ip:${await hmacSha256Hex(c.var.config.JWT_SECRET, `rl:${ipBucket(ip)}`)}`;
}

/**
 * Burst limit: at most RATE_LIMIT_PER_MINUTE requests per key per fixed minute, counted in D1 with
 * one atomic upsert per request. The request over the limit gets 429 RATE_LIMITED + Retry-After.
 * ponytail: fixed window allows up to 2× the limit across a minute boundary; use a sliding window or a
 * Durable Object if that matters.
 */
export const rateLimit = (opts: { now: () => number }) =>
  createMiddleware<AppEnv>(async (c, next) => {
    const now = opts.now();
    const windowStart = Math.floor(now / MINUTE_MS) * MINUTE_MS;
    const [row] = await createDb(c.env.DB)
      .insert(rateLimits)
      .values({ key: await limitKey(c), windowStart, count: 1 })
      .onConflictDoUpdate({
        target: [rateLimits.key, rateLimits.windowStart],
        set: { count: sql`${rateLimits.count} + 1` },
      })
      .returning({ count: rateLimits.count });
    if ((row?.count ?? 0) > c.var.config.RATE_LIMIT_PER_MINUTE) {
      c.header('retry-after', String(Math.ceil((windowStart + MINUTE_MS - now) / 1000)));
      throw new AppError(429, 'RATE_LIMITED', 'Too many requests. Please wait a minute.');
    }
    await next();
  });
