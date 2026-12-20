import { and, asc, eq, inArray, lt } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { receipts } from '../../db/schema';
import { AppError } from '../../lib/errors';
import { newId } from '../../lib/ids';

const DAY_MS = 24 * 60 * 60 * 1000;
type ImageMime = 'image/jpeg' | 'image/png' | 'image/webp';

const notFound = () => new AppError(404, 'RECEIPT_NOT_FOUND', 'Receipt not found');

/**
 * Stores a receipt image. Call only when the user explicitly consented (`store=true`).
 * The object key contains the owner's id; reads always go through the user-scoped row.
 */
export async function storeReceipt(
  db: Db,
  bucket: R2Bucket,
  input: {
    userId: string;
    bytes: Uint8Array;
    mime: ImageMime;
    draftId: string | null;
    retentionDays: number;
  },
  now: number,
) {
  const id = newId('rcp');
  const r2Key = `receipts/${input.userId}/${id}`;
  const retentionUntil = now + input.retentionDays * DAY_MS;
  await bucket.put(r2Key, input.bytes, { httpMetadata: { contentType: input.mime } });
  try {
    await db.insert(receipts).values({
      id,
      userId: input.userId,
      r2Key,
      mime: input.mime,
      sizeBytes: input.bytes.length,
      draftId: input.draftId,
      consentAt: now,
      retentionUntil,
      createdAt: now,
    });
  } catch (err) {
    await bucket.delete(r2Key); // never leave an object without its owner row
    throw err;
  }
  return { id, retentionUntil };
}

async function findReceipt(db: Db, userId: string, id: string) {
  const [row] = await db
    .select()
    .from(receipts)
    .where(and(eq(receipts.id, id), eq(receipts.userId, userId)));
  if (!row) throw notFound();
  return row;
}

/** The caller's own image only; another user's id is indistinguishable from a missing one. */
export async function getReceiptImage(db: Db, bucket: R2Bucket, userId: string, id: string) {
  const row = await findReceipt(db, userId, id);
  const object = await bucket.get(row.r2Key);
  if (!object) throw notFound();
  return { body: object.body, mime: row.mime, size: row.sizeBytes };
}

export async function deleteReceipt(db: Db, bucket: R2Bucket, userId: string, id: string) {
  const row = await findReceipt(db, userId, id);
  await bucket.delete(row.r2Key);
  await db.delete(receipts).where(and(eq(receipts.id, row.id), eq(receipts.userId, userId)));
}

/** Removes every receipt of a user (R2 objects first, then rows). Used by account deletion. */
export async function deleteUserReceipts(db: Db, bucket: R2Bucket, userId: string) {
  const rows = await db
    .select({ id: receipts.id, r2Key: receipts.r2Key })
    .from(receipts)
    .where(eq(receipts.userId, userId));
  await deleteRows(db, bucket, rows);
}

/** Scheduled retention purge. Returns how many receipts were removed. */
export async function purgeExpiredReceipts(db: Db, bucket: R2Bucket, now: number) {
  let removed = 0;
  for (;;) {
    const rows = await db
      .select({ id: receipts.id, r2Key: receipts.r2Key })
      .from(receipts)
      .where(lt(receipts.retentionUntil, now))
      .orderBy(asc(receipts.retentionUntil))
      .limit(100);
    if (rows.length === 0) return removed;
    await deleteRows(db, bucket, rows);
    removed += rows.length;
  }
}

async function deleteRows(db: Db, bucket: R2Bucket, rows: Array<{ id: string; r2Key: string }>) {
  for (let i = 0; i < rows.length; i += 100) {
    const chunk = rows.slice(i, i + 100);
    await bucket.delete(chunk.map((r) => r.r2Key));
    await db.delete(receipts).where(
      inArray(
        receipts.id,
        chunk.map((r) => r.id),
      ),
    );
  }
}
