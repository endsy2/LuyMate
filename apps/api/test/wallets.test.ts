import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { FIXTURES } from '../src/ai/providers/mock.provider';
import { countRows, makeClient, resetData, seedUser, TODAY } from './helpers';

const W = '/api/v1/wallets';
const client = makeClient();
type Wallet = {
  id: string;
  name: string;
  currency: string;
  balanceMinor: number;
  archived: boolean;
};

const addTx = (walletId: string, type: string, amountMinor: number, currency = 'KHR') =>
  client.call('POST', '/api/v1/transactions', 'alice', {
    clientId: crypto.randomUUID(),
    walletId,
    type,
    amountMinor,
    currency,
    categoryKey: type === 'income' ? 'salary' : 'food',
    localDate: TODAY,
  });

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('GET /api/v1/wallets', () => {
  it('balances = opening + income − expense in minor units, deleted rows excluded', async () => {
    await addTx('alice_cash', 'expense', 12_000);
    await addTx('alice_cash', 'income', 50_000);
    const gone = await addTx('alice_cash', 'expense', 7_000);
    await client.call('DELETE', `/api/v1/transactions/${gone.body.id}`, 'alice');
    await addTx('alice_aba', 'expense', 250, 'USD');

    const res = await client.call<{ wallets: Wallet[] }>('GET', W, 'alice');
    expect(res.status).toBe(200);
    expect(res.body.wallets).toEqual([
      { id: 'alice_aba', name: 'ABA', currency: 'USD', balanceMinor: 9_750, archived: false },
      { id: 'alice_cash', name: 'Cash', currency: 'KHR', balanceMinor: 138_000, archived: false },
    ]);
  });

  it("never shows another user's wallets; 401 without token", async () => {
    const res = await client.call<{ wallets: Wallet[] }>('GET', W, 'bob');
    expect(res.body.wallets.map((w) => w.id).sort()).toEqual(['bob_aba', 'bob_cash']);
    expect((await client.call('GET', W, null)).status).toBe(401);
  });
});

describe('POST /api/v1/wallets', () => {
  it('creates a wallet with an opening balance', async () => {
    const res = await client.call('POST', W, 'alice', {
      name: 'វីង',
      currency: 'KHR',
      openingBalanceMinor: 20_000,
    });
    expect(res.status).toBe(201);
    expect(res.body).toMatchObject({ name: 'វីង', currency: 'KHR', balanceMinor: 20_000 });
    expect(res.body.id).toMatch(/^wal_/);
  });

  it('currency other than USD/KHR → 400; fractional or negative opening → 400', async () => {
    for (const body of [
      { name: 'x', currency: 'EUR' },
      { name: 'x', currency: 'THB' },
      { name: 'x', currency: 'USD', openingBalanceMinor: 1.5 },
      { name: 'x', currency: 'USD', openingBalanceMinor: -1 },
    ]) {
      const res = await client.call('POST', W, 'alice', body);
      expect(res.status).toBe(400);
      expect(res.body.error.code).toBe('VALIDATION_ERROR');
    }
    expect(await countRows('wallets')).toBe(4);
  });
});

describe('PATCH /api/v1/wallets/:id', () => {
  it('renames and archives; currency is immutable', async () => {
    const renamed = await client.call('PATCH', `${W}/alice_cash`, 'alice', { name: 'កាបូប' });
    expect(renamed.body).toMatchObject({ name: 'កាបូប', currency: 'KHR', archived: false });
    const cur = await client.call('PATCH', `${W}/alice_cash`, 'alice', { currency: 'USD' });
    expect(cur.status).toBe(400);
    const archived = await client.call('PATCH', `${W}/alice_cash`, 'alice', { archived: true });
    expect(archived.body.archived).toBe(true);
    const row = await env.DB.prepare(
      "SELECT currency FROM wallets WHERE id = 'alice_cash'",
    ).first();
    expect(row).toEqual({ currency: 'KHR' });
    const restored = await client.call('PATCH', `${W}/alice_cash`, 'alice', { archived: false });
    expect(restored.body.archived).toBe(false);
  });

  it("another user's wallet → 404 and unchanged", async () => {
    const res = await client.call('PATCH', `${W}/bob_cash`, 'alice', { name: 'mine' });
    expect(res.status).toBe(404);
    expect((await client.call('DELETE', `${W}/bob_cash`, 'alice')).status).toBe(404);
    const row = await env.DB.prepare("SELECT name FROM wallets WHERE id = 'bob_cash'").first();
    expect(row).toEqual({ name: 'Cash' });
  });
});

describe('DELETE /api/v1/wallets/:id', () => {
  it('deletes an unused wallet but archives one with transactions', async () => {
    const unused = await client.call('DELETE', `${W}/alice_aba`, 'alice');
    expect(unused.body).toEqual({ deleted: true, archived: false });
    await addTx('alice_cash', 'expense', 1_000);
    const used = await client.call('DELETE', `${W}/alice_cash`, 'alice');
    expect(used.body).toEqual({ deleted: false, archived: true });
    const list = await client.call<{ wallets: Wallet[] }>('GET', W, 'alice');
    expect(list.body.wallets).toEqual([
      expect.objectContaining({ id: 'alice_cash', archived: true }),
    ]);
  });
});

describe('assistant wallet resolution', () => {
  it('archived wallets are excluded: archiving the only KHR wallet asks which wallet', async () => {
    await client.call('PATCH', `${W}/alice_cash`, 'alice', { archived: true });
    const km001 = FIXTURES.find((f) => f.id === 'km-001')!;
    const res = await client.call('POST', '/api/v1/assistant/chat', 'alice', {
      message: km001.input,
    });
    expect(res.body.status).toBe('clarification');
    expect(res.body.clarification.reasons).toEqual(['MISSING_WALLET']);
  });
});
