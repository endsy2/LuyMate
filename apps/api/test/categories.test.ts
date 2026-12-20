import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { SYSTEM_CATEGORIES } from '../src/db/system-categories';
import { makeClient, resetData, seedUser, TODAY } from './helpers';

const CATS = '/api/v1/categories';
const client = makeClient();
type Category = { key: string; kind: string; nameKm: string; nameEn: string; system: boolean };

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('GET /api/v1/categories', () => {
  it('lists the 15 system categories with Khmer and English names', async () => {
    const res = await client.call<{ categories: Category[] }>('GET', CATS, 'alice');
    expect(res.status).toBe(200);
    expect(res.body.categories).toHaveLength(SYSTEM_CATEGORIES.length);
    expect(res.body.categories).toContainEqual({
      key: 'food',
      kind: 'expense',
      nameKm: 'អាហារ',
      nameEn: 'Food',
      system: true,
    });
  });

  it("includes the caller's custom categories but never another user's", async () => {
    await client.call('POST', CATS, 'alice', {
      kind: 'expense',
      nameKm: 'អាហារតាមផ្លូវ',
      nameEn: 'Street food',
    });
    const alice = await client.call<{ categories: Category[] }>('GET', CATS, 'alice');
    const bob = await client.call<{ categories: Category[] }>('GET', CATS, 'bob');
    expect(alice.body.categories.at(-1)).toEqual({
      key: 'c_street_food',
      kind: 'expense',
      nameKm: 'អាហារតាមផ្លូវ',
      nameEn: 'Street food',
      system: false,
    });
    expect(bob.body.categories.some((c) => !c.system)).toBe(false);
  });

  it('401 without a token', async () => {
    expect((await client.call('GET', CATS, null)).status).toBe(401);
  });
});

describe('POST /api/v1/categories', () => {
  it('custom key is unique per user: duplicate → 409, another user may reuse it', async () => {
    const body = { kind: 'income', nameKm: 'ការងារបន្ថែម', nameEn: 'Side job' };
    expect((await client.call('POST', CATS, 'alice', body)).status).toBe(201);
    const dup = await client.call('POST', CATS, 'alice', { ...body, nameEn: 'side  JOB!' });
    expect(dup.status).toBe(409);
    expect(dup.body.error.code).toBe('CATEGORY_EXISTS');
    expect((await client.call('POST', CATS, 'bob', body)).status).toBe(201);
  });

  it('nameKm is required; a system key can never be taken', async () => {
    const res = await client.call('POST', CATS, 'alice', { kind: 'expense', nameEn: 'Food' });
    expect(res.status).toBe(400);
    expect(res.body.error).toEqual({ code: 'VALIDATION_ERROR', message: 'Invalid fields: nameKm' });
    const food = await client.call('POST', CATS, 'alice', {
      kind: 'expense',
      nameKm: 'អាហារ',
      nameEn: 'Food',
    });
    expect(food.body.key).toBe('c_food');
  });
});

describe('PATCH /api/v1/categories/:key', () => {
  it('renames a custom category, keeps its key', async () => {
    await client.call('POST', CATS, 'alice', {
      kind: 'expense',
      nameKm: 'កាហ្វេ',
      nameEn: 'Coffee',
    });
    const res = await client.call('PATCH', `${CATS}/c_coffee`, 'alice', { nameKm: 'កាហ្វេទឹកដោះគោ' });
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({ key: 'c_coffee', nameKm: 'កាហ្វេទឹកដោះគោ', nameEn: 'Coffee' });
  });

  it('system categories cannot be renamed → 403, unchanged', async () => {
    const res = await client.call('PATCH', `${CATS}/food`, 'alice', { nameEn: 'Hacked' });
    expect(res.status).toBe(403);
    expect(res.body.error.code).toBe('SYSTEM_CATEGORY_READONLY');
    const row = await env.DB.prepare(
      "SELECT name_en FROM categories WHERE id = 'cat_food'",
    ).first();
    expect(row).toEqual({ name_en: 'Food' });
  });

  it("another user's custom category → 404", async () => {
    await client.call('POST', CATS, 'alice', {
      kind: 'expense',
      nameKm: 'កាហ្វេ',
      nameEn: 'Coffee',
    });
    expect((await client.call('PATCH', `${CATS}/c_coffee`, 'bob', { nameEn: 'x' })).status).toBe(
      404,
    );
  });
});

describe('manual transactions with custom categories', () => {
  const tx = (over: Record<string, unknown>) => ({
    clientId: crypto.randomUUID(),
    walletId: 'alice_cash',
    type: 'expense',
    amountMinor: 5000,
    currency: 'KHR',
    localDate: TODAY,
    ...over,
  });

  it("accepts the caller's own custom key, filters by it, and rejects others'", async () => {
    await client.call('POST', CATS, 'alice', {
      kind: 'expense',
      nameKm: 'កាហ្វេ',
      nameEn: 'Coffee',
    });
    const created = await client.call(
      'POST',
      '/api/v1/transactions',
      'alice',
      tx({ categoryKey: 'c_coffee' }),
    );
    expect(created.status).toBe(201);
    expect(created.body.categoryKey).toBe('c_coffee');
    const list = await client.call('GET', '/api/v1/transactions?categoryKey=c_coffee', 'alice');
    expect(list.body.items).toHaveLength(1);

    const bob = await client.call(
      'POST',
      '/api/v1/transactions',
      'bob',
      tx({ walletId: 'bob_cash', categoryKey: 'c_coffee' }),
    );
    expect(bob.status).toBe(400);
    expect(bob.body.error.code).toBe('UNKNOWN_CATEGORY');
  });

  it('custom income category on an expense → 400 CATEGORY_MISMATCH', async () => {
    await client.call('POST', CATS, 'alice', { kind: 'income', nameKm: 'លក់', nameEn: 'Sales' });
    const res = await client.call(
      'POST',
      '/api/v1/transactions',
      'alice',
      tx({ categoryKey: 'c_sales' }),
    );
    expect(res.body.error.code).toBe('CATEGORY_MISMATCH');
  });

  it('custom-category spending counts in the daily total', async () => {
    await client.call('POST', CATS, 'alice', {
      kind: 'expense',
      nameKm: 'កាហ្វេ',
      nameEn: 'Coffee',
    });
    await client.call('POST', '/api/v1/transactions', 'alice', tx({ categoryKey: 'c_coffee' }));
    const res = await client.call('GET', '/api/v1/analytics/daily', 'alice');
    expect(res.body.expense).toEqual({ USD: 0, KHR: 5000 });
  });
});
