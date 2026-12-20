import { beforeEach, describe, expect, it } from 'vitest';
import { FIXTURES, MockProvider } from '../src/ai/providers/mock.provider';
import { makeClient, NOW, resetData, seedUser, TODAY, tokenFor } from './helpers';

const DAILY = '/api/v1/analytics/daily';
const fixture = (id: string) => FIXTURES.find((f) => f.id === id)!;
const HOUR = 60 * 60 * 1000;

/** Chat a fixture and confirm the draft, as the app does. */
async function saveFixture(client: ReturnType<typeof makeClient>, userId: string, id: string) {
  const chat = await client.post('/api/v1/assistant/chat', userId, { message: fixture(id).input });
  const { draft } = (await chat.json()) as { draft: { id: string } };
  const res = await client.post('/api/v1/assistant/confirm', userId, { draftId: draft.id });
  expect(res.status).toBe(200);
}

async function daily(client: ReturnType<typeof makeClient>, userId: string, query = '') {
  const res = await client.request(`${DAILY}${query}`, {
    headers: { authorization: `Bearer ${await tokenFor(userId)}` },
  });
  return { res, body: (await res.json()) as Record<string, unknown> };
}

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('GET /api/v1/analytics/daily', () => {
  it('after confirming en-001, returns expense {USD: 200, KHR: 8000} for today', async () => {
    const client = makeClient();
    await saveFixture(client, 'alice', 'en-001');
    const { res, body } = await daily(client, 'alice');
    expect(res.status).toBe(200);
    expect(body).toEqual({
      date: TODAY,
      expense: { USD: 200, KHR: 8000 },
      income: { USD: 0, KHR: 0 },
      count: 2,
    });
    // Same result with an explicit date; another day is empty.
    expect((await daily(client, 'alice', `?date=${TODAY}`)).body).toEqual(body);
    expect((await daily(client, 'alice', '?date=2026-12-17')).body).toMatchObject({
      expense: { USD: 0, KHR: 0 },
      count: 0,
    });
  });

  it("never includes another user's transactions", async () => {
    const client = makeClient();
    await saveFixture(client, 'alice', 'en-001');
    const { body } = await daily(client, 'bob');
    expect(body).toMatchObject({ expense: { USD: 0, KHR: 0 }, count: 0 });
  });

  it('rejects invalid dates with 400 without echoing the input', async () => {
    const client = makeClient();
    for (const bad of ['2026-02-30', '18-12-2026', 'today', '2026-12-18T00:00']) {
      const { res, body } = await daily(client, 'alice', `?date=${encodeURIComponent(bad)}`);
      expect(res.status).toBe(400);
      expect(body).toMatchObject({ error: { code: 'VALIDATION_ERROR' } });
      expect(JSON.stringify(body)).not.toContain(bad);
    }
  });

  it('requires authentication', async () => {
    expect((await makeClient().request(DAILY)).status).toBe(401);
  });

  it('uses the Asia/Phnom_Penh day: 23:30 local is still today, 00:30 is the next day', async () => {
    // NOW is 10:00 local (03:00 UTC); 23:30 local = 16:30 UTC, which is still Dec 18 in UTC too,
    // so also check 00:30 local on Dec 19 = 17:30 UTC on Dec 18 (UTC would still say Dec 18).
    const lateEvening = makeClient(new MockProvider(), {}, NOW + 13.5 * HOUR);
    await saveFixture(lateEvening, 'alice', 'en-001');
    expect((await daily(lateEvening, 'alice')).body).toMatchObject({
      date: '2026-12-18',
      count: 2,
    });

    const afterMidnight = makeClient(new MockProvider(), {}, NOW + 14.5 * HOUR);
    expect((await daily(afterMidnight, 'alice')).body).toMatchObject({
      date: '2026-12-19',
      expense: { USD: 0, KHR: 0 },
      count: 0,
    });
  });
});

describe('GET /api/v1/analytics/monthly and /compare', () => {
  const client = makeClient();
  const add = (localDate: string, amountMinor: number, currency = 'KHR', categoryKey = 'food') =>
    client.call('POST', '/api/v1/transactions', 'alice', {
      clientId: crypto.randomUUID(),
      walletId: currency === 'KHR' ? 'alice_cash' : 'alice_aba',
      type: 'expense',
      amountMinor,
      currency,
      categoryKey,
      localDate,
    });

  it('monthly: per-currency totals and byCategory rows with Khmer names, never combined', async () => {
    await add('2026-12-01', 10_000);
    await add('2026-12-18', 5_000);
    await add('2026-12-10', 250, 'USD');
    await add('2026-12-11', 3_000, 'KHR', 'transport');
    await add('2026-11-30', 99_000); // previous month: excluded
    const res = await client.call('GET', '/api/v1/analytics/monthly', 'alice');
    expect(res.status).toBe(200);
    expect(res.body).toEqual({
      month: '2026-12',
      from: '2026-12-01',
      to: '2026-12-31',
      expense: { USD: 250, KHR: 18_000 },
      income: { USD: 0, KHR: 0 },
      count: 4,
      byCategory: [
        {
          categoryKey: 'food',
          nameKm: 'អាហារ',
          nameEn: 'Food',
          currency: 'KHR',
          totalMinor: 15_000,
        },
        {
          categoryKey: 'transport',
          nameKm: 'ការធ្វើដំណើរ',
          nameEn: 'Transport',
          currency: 'KHR',
          totalMinor: 3_000,
        },
        { categoryKey: 'food', nameKm: 'អាហារ', nameEn: 'Food', currency: 'USD', totalMinor: 250 },
      ],
    });
    const nov = await client.call('GET', '/api/v1/analytics/monthly?month=2026-11', 'alice');
    expect(nov.body.expense).toEqual({ USD: 0, KHR: 99_000 });
    expect((await client.call('GET', '/api/v1/analytics/monthly', 'bob')).body.count).toBe(0);
  });

  it('monthly: bad month → 400, no token → 401', async () => {
    for (const q of ['2026-13', '2026-1', 'december']) {
      expect(
        (await client.call('GET', `/api/v1/analytics/monthly?month=${q}`, 'alice')).status,
      ).toBe(400);
    }
    expect((await client.call('GET', '/api/v1/analytics/monthly', null)).status).toBe(401);
  });

  it('compare: this month vs last month with per-currency differences', async () => {
    await add('2026-12-05', 20_000);
    await add('2026-12-05', 100, 'USD');
    await add('2026-11-05', 30_000);
    const res = await client.call('GET', '/api/v1/analytics/compare', 'alice');
    expect(res.status).toBe(200);
    expect(res.body.current).toMatchObject({
      period: 'this_month',
      expense: { USD: 100, KHR: 20_000 },
    });
    expect(res.body.comparison).toMatchObject({
      period: 'last_month',
      from: '2026-11-01',
      to: '2026-11-30',
      expense: { USD: 0, KHR: 30_000 },
    });
    expect(res.body.difference).toEqual({
      expense: { USD: 100, KHR: -10_000 },
      income: { USD: 0, KHR: 0 },
    });
    const explicit = await client.call(
      'GET',
      '/api/v1/analytics/compare?period=today&compareTo=this_month',
      'alice',
    );
    expect(explicit.body.comparison.period).toBe('this_month');
    expect(
      (await client.call('GET', '/api/v1/analytics/compare?period=year', 'alice')).status,
    ).toBe(400);
  });
});
