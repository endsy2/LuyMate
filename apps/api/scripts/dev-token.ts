/**
 * Prints a short-lived HS256 JWT for local testing only.
 * Usage: JWT_SECRET=... pnpm dev:token [userId]   (defaults to the seeded user_dev)
 */
import { sign } from 'hono/jwt';

const secret = process.env.JWT_SECRET;
if (!secret || secret.length < 32) {
  console.error('Set JWT_SECRET (>= 32 chars), matching apps/api/.dev.vars');
  process.exit(1);
}
const sub = process.argv[2] ?? 'user_dev';
const now = Math.floor(Date.now() / 1000);
console.log(await sign({ sub, iat: now, exp: now + 60 * 60 * 8, typ: 'access' }, secret, 'HS256'));
