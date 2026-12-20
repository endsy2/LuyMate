import { lt } from 'drizzle-orm';
import { createDb } from './db/client';
import { rateLimits } from './db/schema';
import type { Bindings } from './env';
import { purgeExpiredReceipts } from './modules/receipts/receipts.service';

/** Daily maintenance (cron in wrangler.jsonc): receipt retention purge, old rate-limit windows. Logs counts only. */
export async function runScheduled(env: Bindings, now: number) {
  const db = createDb(env.DB);
  const receipts = await purgeExpiredReceipts(db, env.RECEIPTS, now);
  const windows = await db.delete(rateLimits).where(lt(rateLimits.windowStart, now - 3_600_000));
  const rateLimitRows = windows.meta.changes;
  console.log(JSON.stringify({ event: 'scheduled', receiptsPurged: receipts, rateLimitRows }));
  return { receipts, rateLimitRows };
}
