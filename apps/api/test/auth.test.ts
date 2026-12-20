import { env } from 'cloudflare:test';
import { verify } from 'hono/jwt';
import { beforeEach, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { MockProvider } from '../src/ai/providers/mock.provider';
import { ipBucket, REFRESH_TOKEN_TTL_MS } from '../src/modules/auth/auth.service';
import { sign } from 'hono/jwt';
import { countRows, resetData } from './helpers';

// Access-token expiry is checked by hono/jwt against the real clock, so auth tests use real time.
const NOW = Date.now();

const REGISTER = '/api/v1/auth/register-device';
const REFRESH = '/api/v1/auth/refresh';
const DEVICE = '3f0c6d2e-8a1b-4c5d-9e7f-1a2b3c4d5e6f';

interface Tokens {
  userId?: string;
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
}

function client(now = NOW, overrides: Record<string, string> = {}) {
  const app = createApp({ provider: () => new MockProvider(), now: () => now });
  const testEnv = { ...env, ...overrides };
  const post = (path: string, body: unknown, headers: Record<string, string> = {}) =>
    app.request(
      path,
      {
        method: 'POST',
        headers: { 'content-type': 'application/json', ...headers },
        body: JSON.stringify(body),
      },
      testEnv,
    );
  return { app, testEnv, post };
}

const register = async (c = client(), deviceId = DEVICE, ip = '203.0.113.7') => {
  const res = await c.post(REGISTER, { deviceId, locale: 'km' }, { 'cf-connecting-ip': ip });
  return {
    res,
    body: (await res.json()) as Tokens & { error?: { code: string; message: string } },
  };
};

beforeEach(resetData);

describe('POST /api/v1/auth/register-device', () => {
  it('creates a user and returns tokens; the access token passes requireAuth', async () => {
    const c = client();
    const { res, body } = await register(c);
    expect(res.status).toBe(201);
    expect(body.expiresIn).toBe(3600);
    expect(body.refreshToken.length).toBeGreaterThanOrEqual(40);

    const payload = await verify(body.accessToken, env.JWT_SECRET, 'HS256');
    expect(payload).toMatchObject({
      sub: body.userId,
      typ: 'access',
      exp: Math.floor(NOW / 1000) + 3600,
    });

    // A protected route accepts it (requireAuth), proving end-to-end use.
    const chat = await c.app.request(
      '/api/v1/assistant/chat',
      {
        method: 'POST',
        headers: {
          authorization: `Bearer ${body.accessToken}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({ message: 'hello' }),
      },
      c.testEnv,
    );
    expect(chat.status).toBe(200);
    expect(
      await env.DB.prepare('SELECT locale FROM users WHERE id = ?').bind(body.userId).first(),
    ).toEqual({ locale: 'km' });
  });

  it('the same deviceId returns the same user and revokes the earlier refresh token', async () => {
    const first = await register();
    const second = await register();
    expect(second.res.status).toBe(200);
    expect(second.body.userId).toBe(first.body.userId);
    expect(await countRows('users')).toBe(1);
    const old = await client().post(REFRESH, { refreshToken: first.body.refreshToken });
    expect(old.status).toBe(401);
  });

  it('stores only SHA-256 hashes of refresh tokens and device ids', async () => {
    const { body } = await register();
    const dump = JSON.stringify([
      (await env.DB.prepare('SELECT * FROM refresh_tokens').all()).results,
      (await env.DB.prepare('SELECT * FROM devices').all()).results,
    ]);
    expect(dump).not.toContain(body.refreshToken);
    expect(dump).not.toContain(DEVICE);
    expect(dump).not.toContain('203.0.113.7');
    const digest = await crypto.subtle.digest(
      'SHA-256',
      new TextEncoder().encode(body.refreshToken),
    );
    const hex = [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, '0')).join('');
    expect(dump).toContain(hex);
  });

  it.each([
    ['missing deviceId', { locale: 'km' }],
    ['not a UUID', { deviceId: 'my-secret-phone-name' }],
    ['bad locale', { deviceId: DEVICE, locale: 'fr' }],
  ])('rejects %s with 400 without echoing input', async (_, body) => {
    const res = await client().post(REGISTER, body);
    expect(res.status).toBe(400);
    const text = await res.text();
    expect(text).toContain('VALIDATION_ERROR');
    expect(text).not.toContain('my-secret-phone-name');
    expect(text).not.toContain('"fr"');
  });

  it('throttles new devices per IP', async () => {
    const c = client(NOW, { AUTH_REGISTER_PER_IP_HOUR: '2' });
    expect((await register(c, crypto.randomUUID())).res.status).toBe(201);
    expect((await register(c, crypto.randomUUID())).res.status).toBe(201);
    const third = await register(c, crypto.randomUUID());
    expect(third.res.status).toBe(429);
    expect(third.body.error?.code).toBe('AUTH_RATE_LIMITED');
    expect((await register(c, crypto.randomUUID(), '198.51.100.9')).res.status).toBe(201);
    // An hour later the same IP may register again.
    expect(
      (
        await register(
          client(NOW + 3_600_001, { AUTH_REGISTER_PER_IP_HOUR: '2' }),
          crypto.randomUUID(),
        )
      ).res.status,
    ).toBe(201);
  });

  it('throttles repeated sign-ins of one device', async () => {
    const c = client(NOW, { AUTH_TOKENS_PER_DEVICE_HOUR: '2' });
    await register(c);
    await register(c);
    expect((await register(c)).res.status).toBe(429);
  });
});

describe('default wallets (LM-020)', () => {
  const walletsOf = async (userId: string) =>
    (
      await env.DB.prepare(
        'SELECT name, currency, opening_balance_minor AS opening FROM wallets WHERE user_id = ? ORDER BY currency',
      )
        .bind(userId)
        .all()
    ).results;

  it('registering creates one KHR and one USD cash wallet at 0, named in Khmer', async () => {
    const { body } = await register();
    expect(await walletsOf(body.userId!)).toEqual([
      { name: 'សាច់ប្រាក់ រៀល', currency: 'KHR', opening: 0 },
      { name: 'សាច់ប្រាក់ ដុល្លារ', currency: 'USD', opening: 0 },
    ]);
  });

  it('uses English names when the user registers with locale en', async () => {
    const res = await client().post(REGISTER, { deviceId: DEVICE, locale: 'en' });
    const body = (await res.json()) as Tokens;
    expect((await walletsOf(body.userId!)).map((w) => w.name)).toEqual(['Cash KHR', 'Cash USD']);
  });

  it('re-registering the same device does not duplicate wallets', async () => {
    await register();
    await register();
    expect(await countRows('wallets')).toBe(2);
  });

  it('a Khmer expense right after registration returns a preview on the new KHR wallet', async () => {
    const c = client();
    const { body } = await register(c);
    const chat = await c.app.request(
      '/api/v1/assistant/chat',
      {
        method: 'POST',
        headers: {
          authorization: `Bearer ${body.accessToken}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({ message: 'ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ' }),
      },
      c.testEnv,
    );
    expect(chat.status).toBe(200);
    const reply = (await chat.json()) as {
      status: string;
      draft: { transactions: { amountMinor: number; currency: string; walletId: string }[] };
    };
    expect(reply.status).toBe('preview');
    const [tx] = reply.draft.transactions;
    expect(tx).toMatchObject({ amountMinor: 12000, currency: 'KHR' });
    const wallet = await env.DB.prepare('SELECT user_id, currency FROM wallets WHERE id = ?')
      .bind(tx!.walletId)
      .first();
    expect(wallet).toEqual({ user_id: body.userId, currency: 'KHR' });
  });
});

describe('POST /api/v1/auth/refresh', () => {
  it('rotates: returns a new pair and the old refresh token stops working', async () => {
    const { body: first } = await register();
    const res = await client().post(REFRESH, { refreshToken: first.refreshToken });
    expect(res.status).toBe(200);
    const next = (await res.json()) as Tokens;
    expect(next.refreshToken).not.toBe(first.refreshToken);
    expect((await verify(next.accessToken, env.JWT_SECRET, 'HS256')).sub).toBe(first.userId);
  });

  it('reusing a rotated token returns 401 and revokes the whole family', async () => {
    const { body: first } = await register();
    const c = client(NOW + 60_000);
    const next = (await (
      await c.post(REFRESH, { refreshToken: first.refreshToken })
    ).json()) as Tokens;

    const reuse = await c.post(REFRESH, { refreshToken: first.refreshToken });
    expect(reuse.status).toBe(401);
    expect(((await reuse.json()) as { error: { code: string } }).error.code).toBe(
      'REFRESH_TOKEN_REUSED',
    );

    // The legitimate newer token is revoked too (attacker and victim both signed out).
    expect((await c.post(REFRESH, { refreshToken: next.refreshToken })).status).toBe(401);
    const active = await env.DB.prepare(
      'SELECT count(*) AS n FROM refresh_tokens WHERE revoked_at IS NULL',
    ).first<{ n: number }>();
    expect(active?.n).toBe(0);
  });

  it('rejects expired refresh tokens', async () => {
    const { body } = await register();
    const res = await client(NOW + REFRESH_TOKEN_TTL_MS + 1).post(REFRESH, {
      refreshToken: body.refreshToken,
    });
    expect(res.status).toBe(401);
  });

  it('rejects unknown tokens and invalid bodies', async () => {
    expect((await client().post(REFRESH, { refreshToken: 'x'.repeat(43) })).status).toBe(401);
    expect((await client().post(REFRESH, {})).status).toBe(400);
  });

  it('expired access tokens are rejected by protected routes', async () => {
    const { body } = await register(client(NOW - 2 * 3_600_000)); // issued 2 h ago, 1 h lifetime
    const c = client();
    const res = await c.app.request(
      '/api/v1/assistant/chat',
      {
        method: 'POST',
        headers: {
          authorization: `Bearer ${body.accessToken}`,
          'content-type': 'application/json',
        },
        body: JSON.stringify({ message: 'hello' }),
      },
      c.testEnv,
    );
    expect(res.status).toBe(401);
  });
});

describe('security review fixes', () => {
  it('buckets IPv6 by /64 so rotating addresses does not bypass the throttle', async () => {
    expect(ipBucket('2001:db8:abcd:12:1::7')).toBe('2001:db8:abcd:12::/64');
    expect(ipBucket('2001:0db8:abcd:0012:ffff:1:2:3')).toBe('2001:db8:abcd:12::/64');
    expect(ipBucket('203.0.113.7')).toBe('203.0.113.7');
    const c = client(NOW, { AUTH_REGISTER_PER_IP_HOUR: '1' });
    expect((await register(c, crypto.randomUUID(), '2001:db8:abcd:12::1')).res.status).toBe(201);
    expect((await register(c, crypto.randomUUID(), '2001:db8:abcd:12::2')).res.status).toBe(429);
  });

  it('refreshes do not count against the device sign-in limit', async () => {
    const c = client(NOW, { AUTH_TOKENS_PER_DEVICE_HOUR: '2' });
    let { body } = await register(c);
    for (let i = 0; i < 3; i++) {
      body = (await (await c.post(REFRESH, { refreshToken: body.refreshToken })).json()) as Tokens;
    }
    expect((await register(c)).res.status).toBe(200);
  });

  it('protected routes reject JWTs that are not access tokens', async () => {
    const iat = Math.floor(NOW / 1000);
    const other = await sign({ sub: 'usr_x', iat, exp: iat + 600 }, env.JWT_SECRET, 'HS256');
    const c = client();
    const res = await c.app.request(
      '/api/v1/assistant/chat',
      {
        method: 'POST',
        headers: { authorization: `Bearer ${other}`, 'content-type': 'application/json' },
        body: JSON.stringify({ message: 'hello' }),
      },
      c.testEnv,
    );
    expect(res.status).toBe(401);
  });
});
