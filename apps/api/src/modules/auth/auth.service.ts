import { sign } from 'hono/jwt';
import type { Db } from '../../db/client';
import type { Config } from '../../env';
import { hmacSha256Hex, ipBucket, randomToken, sha256Hex } from '../../lib/crypto';
import { AppError } from '../../lib/errors';
import { newId } from '../../lib/ids';
import * as repo from './auth.repository';

export const ACCESS_TOKEN_TTL_SECONDS = 60 * 60;
export const REFRESH_TOKEN_TTL_MS = 30 * 24 * 60 * 60 * 1000;
const HOUR_MS = 60 * 60 * 1000;

export interface TokenPair {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
}

const unauthenticated = (message: string, code = 'UNAUTHENTICATED') =>
  new AppError(401, code, message);
const rateLimited = () =>
  new AppError(429, 'AUTH_RATE_LIMITED', 'Too many sign-in attempts. Please try again later.');

async function newRefreshRow(
  input: { userId: string; deviceId: string; familyId: string },
  now: number,
) {
  const refreshToken = randomToken();
  const row = {
    id: newId('rt'),
    userId: input.userId,
    deviceId: input.deviceId,
    familyId: input.familyId,
    tokenHash: await sha256Hex(refreshToken),
    expiresAt: now + REFRESH_TOKEN_TTL_MS,
    createdAt: now,
  };
  return { refreshToken, row };
}

async function accessTokenFor(cfg: Config, userId: string, now: number) {
  const iat = Math.floor(now / 1000);
  return sign(
    { sub: userId, iat, exp: iat + ACCESS_TOKEN_TTL_SECONDS, typ: 'access' },
    cfg.JWT_SECRET,
    'HS256',
  );
}

async function issueTokens(
  db: Db,
  cfg: Config,
  input: { userId: string; deviceId: string; familyId: string },
  now: number,
): Promise<TokenPair> {
  const { refreshToken, row } = await newRefreshRow(input, now);
  await repo.insertRefreshToken(db, row);
  return {
    accessToken: await accessTokenFor(cfg, input.userId, now),
    refreshToken,
    expiresIn: ACCESS_TOKEN_TTL_SECONDS,
  };
}

/**
 * Anonymous device registration (prototype auth, see LM-014 for the production method).
 * The client's random deviceId acts as the device credential: whoever holds it can sign in as that
 * device's user. A known device signs in again and its earlier refresh tokens are revoked.
 */
export async function registerDevice(
  db: Db,
  cfg: Config,
  input: { deviceId: string; locale: 'km' | 'en'; ip: string },
  now: number,
  attempt = 0,
): Promise<TokenPair & { userId: string; created: boolean }> {
  const deviceIdHash = await sha256Hex(input.deviceId);
  const existing = await repo.findDeviceByHash(db, deviceIdHash);

  if (existing) {
    if (
      (await repo.countSignInsForDeviceSince(db, existing.id, now - HOUR_MS)) >=
      cfg.AUTH_TOKENS_PER_DEVICE_HOUR
    ) {
      throw rateLimited();
    }
    await repo.revokeDeviceTokens(db, existing.id, now);
    await repo.touchDevice(db, existing.id, now);
    const tokens = await issueTokens(
      db,
      cfg,
      { userId: existing.userId, deviceId: existing.id, familyId: newId('fam') },
      now,
    );
    return { ...tokens, userId: existing.userId, created: false };
  }

  // ponytail: count-then-insert throttle in D1; concurrent bursts can exceed it slightly (see KI-03).
  const ipHash = await hmacSha256Hex(cfg.JWT_SECRET, `ip:${ipBucket(input.ip)}`);
  if (
    (await repo.countDevicesFromIpSince(db, ipHash, now - HOUR_MS)) >= cfg.AUTH_REGISTER_PER_IP_HOUR
  ) {
    throw rateLimited();
  }

  const userId = newId('usr');
  const deviceId = newId('dev');
  try {
    await repo.createUserWithDevice(db, {
      userId,
      deviceId,
      deviceIdHash,
      ipHash,
      locale: input.locale,
      now,
    });
  } catch (err) {
    // A concurrent request registered the same device first: continue as a known device.
    if (attempt === 0 && (await repo.findDeviceByHash(db, deviceIdHash))) {
      return registerDevice(db, cfg, input, now, 1);
    }
    throw err;
  }
  const tokens = await issueTokens(db, cfg, { userId, deviceId, familyId: newId('fam') }, now);
  return { ...tokens, userId, created: true };
}

/** Rotates a refresh token. Reuse of a rotated/revoked token revokes the whole family. */
export async function refreshSession(
  db: Db,
  cfg: Config,
  refreshToken: string,
  now: number,
): Promise<TokenPair> {
  const row = await repo.findRefreshToken(db, await sha256Hex(refreshToken));
  if (!row) throw unauthenticated('Invalid refresh token');
  if (row.revokedAt !== null) {
    await repo.revokeFamily(db, row.familyId, now);
    throw unauthenticated('Refresh token was already used', 'REFRESH_TOKEN_REUSED');
  }
  if (row.expiresAt <= now) throw unauthenticated('Refresh token expired');

  const { refreshToken: nextToken, row: next } = await newRefreshRow(row, now);
  if (!(await repo.rotateToken(db, row.id, next, now))) {
    // Lost a race with another refresh using the same token: treat as reuse.
    await repo.revokeFamily(db, row.familyId, now);
    throw unauthenticated('Refresh token was already used', 'REFRESH_TOKEN_REUSED');
  }
  await repo.touchDevice(db, row.deviceId, now);
  return {
    accessToken: await accessTokenFor(cfg, row.userId, now),
    refreshToken: nextToken,
    expiresIn: ACCESS_TOKEN_TTL_SECONDS,
  };
}

export { ipBucket };
