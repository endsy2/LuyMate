import { and, count, countDistinct, eq, gt, isNull } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { devices, refreshTokens, users, wallets } from '../../db/schema';
import { defaultWalletRows } from '../wallets/wallets.repository';

export const findDeviceByHash = async (db: Db, deviceIdHash: string) =>
  (await db.select().from(devices).where(eq(devices.deviceIdHash, deviceIdHash)))[0];

export const findRefreshToken = async (db: Db, tokenHash: string) =>
  (await db.select().from(refreshTokens).where(eq(refreshTokens.tokenHash, tokenHash)))[0];

export async function countDevicesFromIpSince(db: Db, ipHash: string, since: number) {
  const [row] = await db
    .select({ n: count() })
    .from(devices)
    .where(and(eq(devices.createdIpHash, ipHash), gt(devices.createdAt, since)));
  return row?.n ?? 0;
}

/** Sign-ins (new token families) for a device since a time; refreshes stay in their family and don't count. */
export async function countSignInsForDeviceSince(db: Db, deviceId: string, since: number) {
  const [row] = await db
    .select({ n: countDistinct(refreshTokens.familyId) })
    .from(refreshTokens)
    .where(and(eq(refreshTokens.deviceId, deviceId), gt(refreshTokens.createdAt, since)));
  return row?.n ?? 0;
}

export async function createUserWithDevice(
  db: Db,
  input: {
    userId: string;
    deviceId: string;
    deviceIdHash: string;
    ipHash: string;
    locale: 'km' | 'en';
    now: number;
  },
) {
  await db.batch([
    db.insert(users).values({ id: input.userId, locale: input.locale, createdAt: input.now }),
    db.insert(devices).values({
      id: input.deviceId,
      userId: input.userId,
      deviceIdHash: input.deviceIdHash,
      createdIpHash: input.ipHash,
      lastSeenAt: input.now,
      createdAt: input.now,
    }),
    db.insert(wallets).values(defaultWalletRows(input.userId, input.locale, input.now)),
  ]);
}

export const touchDevice = (db: Db, deviceId: string, now: number) =>
  db.update(devices).set({ lastSeenAt: now }).where(eq(devices.id, deviceId));

export const insertRefreshToken = (db: Db, row: typeof refreshTokens.$inferInsert) =>
  db.insert(refreshTokens).values(row);

export const revokeDeviceTokens = (db: Db, deviceId: string, now: number) =>
  db
    .update(refreshTokens)
    .set({ revokedAt: now })
    .where(and(eq(refreshTokens.deviceId, deviceId), isNull(refreshTokens.revokedAt)));

export const revokeFamily = (db: Db, familyId: string, now: number) =>
  db
    .update(refreshTokens)
    .set({ revokedAt: now })
    .where(and(eq(refreshTokens.familyId, familyId), isNull(refreshTokens.revokedAt)));

/**
 * Revokes the token (only if still active) and inserts its replacement in one atomic batch.
 * Returns false if another request rotated it first; the caller then revokes the family,
 * which also revokes the replacement inserted here.
 */
export async function rotateToken(
  db: Db,
  id: string,
  replacement: typeof refreshTokens.$inferInsert,
  now: number,
) {
  const [update] = await db.batch([
    db
      .update(refreshTokens)
      .set({ revokedAt: now, replacedById: replacement.id })
      .where(and(eq(refreshTokens.id, id), isNull(refreshTokens.revokedAt))),
    db.insert(refreshTokens).values(replacement),
  ]);
  return update.meta.changes === 1;
}
