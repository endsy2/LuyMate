import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { FIXTURES } from '../src/ai/providers/mock.provider';
import { makeClient, resetData, seedUser, TODAY } from './helpers';

const client = makeClient();
const jpeg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, ...new Array(64).fill(1)]);
const USER_TABLES = [
  'wallets',
  'categories',
  'transactions',
  'transfers',
  'budgets',
  'savings_goals',
  'savings_contributions',
  'receipts',
  'devices',
  'refresh_tokens',
  'assistant_drafts',
  'assistant_contexts',
  'ai_usage',
];
const countFor = async (table: string, userId: string) =>
  (await env.DB.prepare(`SELECT count(*) AS n FROM ${table} WHERE user_id = ?`)
    .bind(userId)
    .first<{ n: number }>())!.n;

/** A real registered user (device + refresh token) with data in every table. */
async function registerWithData(locale = 'km') {
  const reg = await client.call('POST', '/api/v1/auth/register-device', null, {
    deviceId: crypto.randomUUID(),
    locale,
  });
  const { userId, refreshToken } = reg.body as { userId: string; refreshToken: string };
  const wallets = (await client.call('GET', '/api/v1/wallets', userId)).body.wallets as Array<{
    id: string;
    currency: string;
  }>;
  const khr = wallets.find((w) => w.currency === 'KHR')!.id;
  const usd = wallets.find((w) => w.currency === 'USD')!.id;
  const extra = await client.call('POST', '/api/v1/wallets', userId, {
    name: 'ABA',
    currency: 'USD',
    openingBalanceMinor: 10_000,
  });
  await client.call('POST', '/api/v1/categories', userId, {
    kind: 'expense',
    nameKm: 'កាហ្វេ',
    nameEn: 'Coffee',
  });
  await client.call('POST', '/api/v1/transactions', userId, {
    clientId: crypto.randomUUID(),
    walletId: khr,
    type: 'expense',
    amountMinor: 5_000,
    currency: 'KHR',
    categoryKey: 'c_coffee',
    localDate: TODAY,
  });
  await client.call('POST', '/api/v1/transfers', userId, {
    clientId: crypto.randomUUID(),
    fromWalletId: extra.body.id,
    toWalletId: usd,
    amountMinor: 1_000,
    currency: 'USD',
  });
  await client.call('PUT', '/api/v1/budgets', userId, {
    categoryKey: 'food',
    currency: 'KHR',
    month: '2026-12',
    limitMinor: 100_000,
  });
  const goal = await client.call('POST', '/api/v1/savings-goals', userId, {
    name: 'ម៉ូតូ',
    currency: 'USD',
    targetMinor: 50_000,
  });
  await client.call('POST', `/api/v1/savings-goals/${goal.body.id}/contributions`, userId, {
    clientId: crypto.randomUUID(),
    walletId: usd,
    amountMinor: 500,
  });
  const chat = await client.call('POST', '/api/v1/assistant/chat', userId, {
    message: FIXTURES.find((f) => f.id === 'km-001')!.input,
  });
  await client.call('POST', '/api/v1/assistant/confirm', userId, { draftId: chat.body.draft.id });
  const form = new FormData();
  form.append('image', new File([jpeg], 'r.jpg', { type: 'image/jpeg' }));
  form.append('store', 'true');
  await client.postForm('/api/v1/assistant/receipt', userId, form);
  await client.call('POST', '/api/v1/assistant/chat', userId, {
    message: FIXTURES.find((f) => f.id === 'km-010')!.input, // last: any later request would clear the context
  });
  return { userId, refreshToken };
}

beforeEach(async () => {
  await resetData();
  const all = await env.RECEIPTS.list();
  if (all.objects.length) await env.RECEIPTS.delete(all.objects.map((o) => o.key));
  await seedUser('bob');
});

describe('GET /api/v1/users/me/export (LM-132)', () => {
  it("contains only the caller's rows and no hashes or secrets", async () => {
    const alice = await registerWithData();
    const bob = await registerWithData('en');
    const res = await client.call('GET', '/api/v1/users/me/export', alice.userId);
    expect(res.status).toBe(200);
    expect(res.headers.get('content-disposition')).toContain('attachment');
    const data = res.body;
    expect(data.user.id).toBe(alice.userId);
    for (const key of [
      'wallets',
      'categories',
      'transactions',
      'transfers',
      'budgets',
      'savingsGoals',
      'savingsContributions',
      'receipts',
      'devices',
      'aiUsage',
    ]) {
      expect(data[key].length, key).toBeGreaterThan(0);
    }
    expect(data.wallets).toHaveLength(3);
    expect(data.transactions).toHaveLength(4); // manual + 2 transfer legs + confirmed draft
    const text = JSON.stringify(data);
    expect(text).not.toContain(bob.userId);
    expect(text).not.toContain('bob_');
    for (const secret of [
      'deviceIdHash',
      'tokenHash',
      'createdIpHash',
      'r2Key',
      alice.refreshToken,
    ])
      expect(text).not.toContain(secret);
  });

  it('401 without token', async () => {
    expect((await client.call('GET', '/api/v1/users/me/export', null)).status).toBe(401);
  });
});

describe('DELETE /api/v1/users/me (LM-132)', () => {
  it('requires confirm=DELETE', async () => {
    const alice = await registerWithData();
    for (const q of ['', '?confirm=yes']) {
      const res = await client.call('DELETE', `/api/v1/users/me${q}`, alice.userId);
      expect(res.status).toBe(400);
    }
    expect(await countFor('wallets', alice.userId)).toBe(3);
  });

  it('removes every user row and R2 object, revokes tokens, keeps other users, is repeatable', async () => {
    const alice = await registerWithData();
    const bob = await registerWithData('en');
    for (const t of USER_TABLES) expect(await countFor(t, alice.userId), t).toBeGreaterThan(0);
    expect((await env.RECEIPTS.list()).objects).toHaveLength(2);
    const bobCounts = await Promise.all(USER_TABLES.map((t) => countFor(t, bob.userId)));

    const res = await client.call('DELETE', '/api/v1/users/me?confirm=DELETE', alice.userId);
    expect(res.status).toBe(202);
    expect(res.body).toEqual({ deleted: true });

    for (const t of USER_TABLES) expect(await countFor(t, alice.userId), t).toBe(0);
    expect(
      await env.DB.prepare('SELECT count(*) AS n FROM users WHERE id = ?')
        .bind(alice.userId)
        .first(),
    ).toEqual({ n: 0 });
    // AI usage is kept only anonymized (app-wide quota).
    expect(await countFor('ai_usage', 'deleted')).toBeGreaterThan(0);
    const objects = (await env.RECEIPTS.list()).objects.map((o) => o.key);
    expect(objects).toHaveLength(1);
    expect(objects[0]).toContain(bob.userId);
    expect(await Promise.all(USER_TABLES.map((t) => countFor(t, bob.userId)))).toEqual(bobCounts);

    // Tokens: refresh fails, the still-unexpired access token is rejected.
    const refresh = await client.call('POST', '/api/v1/auth/refresh', null, {
      refreshToken: alice.refreshToken,
    });
    expect(refresh.status).toBe(401);
    expect((await client.call('GET', '/api/v1/users/me', alice.userId)).status).toBe(401);
    expect((await client.call('GET', '/api/v1/wallets', alice.userId)).status).toBe(401);

    // Retrying (e.g. after a lost response) is safe.
    const again = await client.call('DELETE', '/api/v1/users/me?confirm=DELETE', alice.userId);
    expect(again.status).toBe(202);
  });
});
