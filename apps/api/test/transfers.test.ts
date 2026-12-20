import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { FIXTURES } from '../src/ai/providers/mock.provider';
import { countRows, makeClient, resetData, seedUser, TODAY } from './helpers';

const T = '/api/v1/transfers';
const client = makeClient();
const en011 = FIXTURES.find((f) => f.id === 'en-011')!;

async function balances(user = 'alice') {
  const res = await client.call('GET', '/api/v1/wallets', user);
  return Object.fromEntries(
    (res.body.wallets as Array<{ id: string; balanceMinor: number }>).map((w) => [
      w.id,
      w.balanceMinor,
    ]),
  );
}
const transfer = (over: Record<string, unknown> = {}, user = 'alice') =>
  client.call('POST', T, user, {
    clientId: crypto.randomUUID(),
    fromWalletId: 'alice_aba',
    toWalletId: 'alice_usd_cash',
    amountMinor: 5_000,
    currency: 'USD',
    ...over,
  });

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
  await env.DB.prepare(
    "INSERT INTO wallets (id, user_id, name, currency, opening_balance_minor) VALUES ('alice_usd_cash', 'alice', 'Cash USD', 'USD', 0)",
  ).run();
});

describe('POST /api/v1/transfers', () => {
  it('moves money between same-currency wallets: both balances change, idempotent on clientId', async () => {
    const body = { clientId: crypto.randomUUID(), note: 'ដកលុយ' };
    const res = await transfer(body);
    expect(res.status).toBe(201);
    expect(res.body).toMatchObject({
      fromWalletId: 'alice_aba',
      toWalletId: 'alice_usd_cash',
      amountMinor: 5_000,
      currency: 'USD',
      localDate: TODAY,
      note: 'ដកលុយ',
    });
    expect(await balances()).toMatchObject({ alice_aba: 5_000, alice_usd_cash: 5_000 });

    const again = await transfer({ ...body, amountMinor: 1 });
    expect(again.status).toBe(200);
    expect(again.body).toEqual(res.body);
    expect(await countRows('transfers')).toBe(1);
    expect(await countRows('transactions')).toBe(2);
  });

  it('different currencies → 409, nothing saved, balances unchanged', async () => {
    const before = await balances();
    const res = await transfer({ toWalletId: 'alice_cash' });
    expect([res.status, res.body.error.code]).toEqual([409, 'CURRENCY_MISMATCH']);
    const khr = await transfer({ toWalletId: 'alice_cash', currency: 'KHR', amountMinor: 20_000 });
    expect(khr.status).toBe(409);
    expect(await balances()).toEqual(before);
    expect(await countRows('transfers')).toBe(0);
    expect(await countRows('transactions')).toBe(0);
  });

  it('same wallet → 400; another user’s or an archived wallet → 404; bad amount → 400', async () => {
    expect((await transfer({ toWalletId: 'alice_aba' })).body.error.code).toBe('SAME_WALLET');
    expect((await transfer({ toWalletId: 'bob_aba' })).status).toBe(404);
    await env.DB.prepare("UPDATE wallets SET archived_at = 1 WHERE id = 'alice_usd_cash'").run();
    expect((await transfer()).status).toBe(404);
    for (const amountMinor of [0, -5, 1.5]) {
      expect((await transfer({ amountMinor })).body.error.code).toBe('VALIDATION_ERROR');
    }
    expect(await countRows('transfers')).toBe(0);
  });

  it('is not spending or income: totals, budgets and transaction lists ignore the legs', async () => {
    const res = await transfer();
    const daily = await client.call('GET', '/api/v1/analytics/daily', 'alice');
    expect(daily.body).toMatchObject({ expense: { USD: 0, KHR: 0 }, income: { USD: 0, KHR: 0 } });
    expect((await client.call('GET', '/api/v1/transactions', 'alice')).body.items).toEqual([]);
    // Legs cannot be edited or deleted one by one.
    expect(
      (await client.call('DELETE', `/api/v1/transactions/${res.body.id}_out`, 'alice')).status,
    ).toBe(404);
    expect(
      (
        await client.call('PATCH', `/api/v1/transactions/${res.body.id}_in`, 'alice', {
          amountMinor: 1,
        })
      ).status,
    ).toBe(404);
  });

  it('list is user-scoped; delete reverts both balances together; other user → 404', async () => {
    const res = await transfer();
    expect((await client.call('GET', T, 'bob')).body.items).toEqual([]);
    expect((await client.call('GET', T, 'alice')).body.items).toHaveLength(1);
    expect((await client.call('DELETE', `${T}/${res.body.id}`, 'bob')).status).toBe(404);
    expect((await client.call('DELETE', `${T}/${res.body.id}`, 'alice')).status).toBe(204);
    expect(await balances()).toMatchObject({ alice_aba: 10_000, alice_usd_cash: 0 });
    expect((await client.call('DELETE', `${T}/${res.body.id}`, 'alice')).status).toBe(404);
  });
});

describe('CREATE_TRANSFER via the assistant', () => {
  it('en-011 returns a transfer preview; confirm moves the money once', async () => {
    const chat = await client.call('POST', '/api/v1/assistant/chat', 'alice', {
      message: en011.input,
      locale: 'en',
    });
    expect(chat.body.status).toBe('preview');
    expect(chat.body.draft).toMatchObject({
      kind: 'transfer',
      transactions: [],
      target: null,
      transfer: {
        fromWalletId: 'alice_aba',
        toWalletId: 'alice_usd_cash',
        amountMinor: 5_000,
        currency: 'USD',
        localDate: TODAY,
      },
    });
    expect(chat.body.message.text).toBe(
      'Please review and confirm:\n• Transfer $50.00 from ABA to Cash USD today',
    );
    expect(await countRows('transfers')).toBe(0);

    const id = chat.body.draft.id;
    const confirm = await client.call('POST', '/api/v1/assistant/confirm', 'alice', {
      draftId: id,
    });
    expect(confirm.body).toMatchObject({
      replayed: false,
      transactionIds: [`${id}_t_in`, `${id}_t_out`],
      message: { text: 'បានផ្ទេរ $៥០.០០ រួចរាល់។', locale: 'km' },
    });
    const replay = await client.call('POST', '/api/v1/assistant/confirm', 'alice', { draftId: id });
    expect(replay.body).toMatchObject({
      replayed: true,
      transactionIds: confirm.body.transactionIds,
    });
    expect(await balances()).toMatchObject({ alice_aba: 5_000, alice_usd_cash: 5_000 });
    expect(await countRows('transfers')).toBe(1);
  });

  it('when "cash" is only a KHR wallet → CURRENCY_MISMATCH clarification, no draft', async () => {
    await env.DB.prepare("DELETE FROM wallets WHERE id = 'alice_usd_cash'").run();
    const chat = await client.call('POST', '/api/v1/assistant/chat', 'alice', {
      message: en011.input,
    });
    expect(chat.body.status).toBe('clarification');
    expect(chat.body.clarification.reasons).toEqual(['CURRENCY_MISMATCH']);
    expect(chat.body.message.text).toBe('កាបូបទាំងពីរត្រូវតែប្រើរូបិយប័ណ្ណដូចគ្នា។ ខ្ញុំមិនប្តូររៀល និងដុល្លារទេ។');
    expect(await countRows('assistant_drafts')).toBe(0);
  });

  it('a transfer draft cannot be edited with PATCH /drafts', async () => {
    const chat = await client.call('POST', '/api/v1/assistant/chat', 'alice', {
      message: en011.input,
    });
    const res = await client.call(
      'PATCH',
      `/api/v1/assistant/drafts/${chat.body.draft.id}`,
      'alice',
      {
        transactions: [
          {
            type: 'expense',
            amountMinor: 100,
            currency: 'USD',
            categoryKey: 'food',
            walletId: 'alice_aba',
            localDate: TODAY,
            note: null,
          },
        ],
      },
    );
    expect([res.status, res.body.error.code]).toEqual([409, 'DRAFT_NOT_EDITABLE']);
  });
});
