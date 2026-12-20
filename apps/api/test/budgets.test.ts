import { beforeEach, describe, expect, it } from 'vitest';
import { FIXTURES } from '../src/ai/providers/mock.provider';
import { countRows, makeClient, resetData, seedUser } from './helpers';

const B = '/api/v1/budgets';
const client = makeClient();
const put = (body: Record<string, unknown>, user = 'alice') =>
  client.call('PUT', B, user, {
    categoryKey: 'food',
    currency: 'KHR',
    month: '2026-12',
    limitMinor: 100_000,
    ...body,
  });
const spend = (amountMinor: number, over: Record<string, unknown> = {}) =>
  client.call('POST', '/api/v1/transactions', 'alice', {
    clientId: crypto.randomUUID(),
    walletId: 'alice_cash',
    type: 'expense',
    amountMinor,
    currency: 'KHR',
    categoryKey: 'food',
    localDate: '2026-12-10',
    ...over,
  });

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('budgets', () => {
  it('status is computed from transactions in minor units, per currency and month', async () => {
    await put({});
    await spend(30_000);
    await spend(15_000, { localDate: '2026-12-18' });
    await spend(99_000, { localDate: '2026-11-30' }); // other month
    await spend(5_000, { categoryKey: 'transport' }); // other category
    await spend(300, { walletId: 'alice_aba', currency: 'USD' }); // other currency
    const gone = await spend(7_000);
    await client.call('DELETE', `/api/v1/transactions/${gone.body.id}`, 'alice');

    const res = await client.call('GET', `${B}?month=2026-12`, 'alice');
    expect(res.status).toBe(200);
    expect(res.body.budgets).toEqual([
      {
        id: expect.stringMatching(/^bud_/),
        categoryKey: 'food',
        nameKm: 'អាហារ',
        nameEn: 'Food',
        currency: 'KHR',
        month: '2026-12',
        limitMinor: 100_000,
        spentMinor: 45_000,
        remainingMinor: 55_000,
      },
    ]);
    // Defaults to the current month.
    expect((await client.call('GET', B, 'alice')).body.month).toBe('2026-12');
  });

  it('over budget → negative remaining', async () => {
    await put({ limitMinor: 10_000 });
    await spend(12_500);
    expect((await client.call('GET', B, 'alice')).body.budgets[0].remainingMinor).toBe(-2_500);
  });

  it('unique per user/category/currency/month: PUT again replaces the limit', async () => {
    const first = await put({});
    const second = await put({ limitMinor: 80_000 });
    expect(second.body.id).toBe(first.body.id);
    expect(second.body.limitMinor).toBe(80_000);
    await put({ currency: 'USD', limitMinor: 5_000 });
    await put({ month: '2027-01' });
    await put({}, 'bob');
    expect(await countRows('budgets')).toBe(4);
  });

  it('cross-user → 404 and invisible', async () => {
    const alice = await put({});
    expect((await client.call('DELETE', `${B}/${alice.body.id}`, 'bob')).status).toBe(404);
    expect((await client.call('GET', B, 'bob')).body.budgets).toEqual([]);
    expect((await client.call('DELETE', `${B}/${alice.body.id}`, 'alice')).status).toBe(204);
    expect(await countRows('budgets')).toBe(0);
  });

  it('validation: limit integer > 0, known expense category, month format', async () => {
    const cases: Array<[Record<string, unknown>, string]> = [
      [{ limitMinor: 0 }, 'VALIDATION_ERROR'],
      [{ limitMinor: 10.5 }, 'VALIDATION_ERROR'],
      [{ month: '2026-13' }, 'VALIDATION_ERROR'],
      [{ currency: 'EUR' }, 'VALIDATION_ERROR'],
      [{ categoryKey: 'salary' }, 'CATEGORY_MISMATCH'],
      [{ categoryKey: 'c_unknown' }, 'UNKNOWN_CATEGORY'],
    ];
    for (const [body, code] of cases) {
      const res = await put(body);
      expect([res.status, res.body.error.code]).toEqual([400, code]);
    }
  });
});

describe('budget status in the assistant (LM-091)', () => {
  const ask = (locale: string, user = 'alice') =>
    client.call('POST', '/api/v1/assistant/chat', user, {
      message: FIXTURES.find((f) => f.id === 'en-012')!.input,
      locale,
    });

  it('en-012 answers with spent/limit per currency (km with Khmer digits, en)', async () => {
    await put({});
    await put({ currency: 'USD', limitMinor: 5_000 });
    await put({ categoryKey: 'transport' }); // other category: not in the answer
    await spend(45_000);
    await spend(6_000, { walletId: 'alice_aba', currency: 'USD' });

    const km = await ask('km');
    expect(km.body.status).toBe('answer');
    expect(km.body.intent).toBe('GET_BUDGET_STATUS');
    expect(km.body.message.text).toBe(
      'ថវិកាខែនេះ៖\n• អាហារ: ចាយ ៤៥,០០០ ៛ នៃ ១០០,០០០ ៛ (នៅសល់ ៥៥,០០០ ៛)\n• អាហារ: ចាយ $៦០.០០ នៃ $៥០.០០ (លើស $១០.០០)',
    );
    expect(km.body.data.budgets.map((b: { currency: string }) => b.currency)).toEqual([
      'KHR',
      'USD',
    ]);
    const en = await ask('en');
    expect(en.body.message.text).toBe(
      'Budgets this month:\n• Food: spent 45,000 ៛ of 100,000 ៛ (55,000 ៛ left)\n• Food: spent $60.00 of $50.00 ($10.00 over)',
    );
  });

  it("no budget → helpful message; another user's budget is never used", async () => {
    await put({}, 'bob');
    const km = await ask('km');
    expect(km.body.status).toBe('answer');
    expect(km.body.message.text).toBe(
      'អ្នកមិនទាន់មានថវិកាសម្រាប់ អាហារ ខែនេះទេ។ អ្នកអាចកំណត់វានៅក្នុងទំព័រថវិកា។',
    );
    expect((await ask('en')).body.message.text).toBe(
      "You don't have a Food budget for this month yet. You can set one in Budgets.",
    );
  });
});
