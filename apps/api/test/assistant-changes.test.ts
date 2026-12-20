import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { FIXTURES, MockProvider } from '../src/ai/providers/mock.provider';
import type { ModelIntent } from '../src/ai/schemas/intent.schema';
import { countRows, makeClient, resetData, seedUser } from './helpers';

const CHAT = '/api/v1/assistant/chat';
const CONFIRM = '/api/v1/assistant/confirm';
const en010 = FIXTURES.find((f) => f.id === 'en-010')!;
const client = makeClient();

/** A model that reads "change my last transaction to <amountText>" as UPDATE_TRANSACTION. */
const updateModel = (amountText: string, categoryKey: string | null = null) =>
  new MockProvider({
    understand: async () => {
      const intent: ModelIntent = {
        intent: 'UPDATE_TRANSACTION',
        confidence: 0.95,
        language: 'en',
        transcript: null,
        transactions: [
          {
            type: 'expense',
            amountText,
            amount: null,
            currency: null,
            categoryKey: categoryKey as ModelIntent['transactions'][number]['categoryKey'],
            description: null,
            dayOffset: null,
            isoDate: null,
            walletHint: null,
          },
        ],
        query: null,
        clarificationNeeded: false,
        injectionSuspected: false,
      };
      return { rawText: JSON.stringify(intent), usage: {} };
    },
  });

async function addTx(user: string, amountMinor: number, localDate = '2026-12-17') {
  const res = await client.call('POST', '/api/v1/transactions', user, {
    clientId: crypto.randomUUID(),
    walletId: `${user}_cash`,
    type: 'expense',
    amountMinor,
    currency: 'KHR',
    categoryKey: 'food',
    localDate,
    note: 'បាយថ្ងៃត្រង់',
  });
  return res.body.id as string;
}
const row = (id: string) =>
  env.DB.prepare(
    'SELECT amount_minor, category_id, local_date, note, deleted_at FROM transactions WHERE id = ?',
  )
    .bind(id)
    .first<Record<string, unknown>>();

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('DELETE_TRANSACTION via the assistant (LM-054)', () => {
  it('en-010 previews the latest transaction; nothing changes until confirm; confirm is idempotent', async () => {
    await addTx('alice', 5_000, '2026-12-16');
    const latest = await addTx('alice', 12_000);
    const chat = await client.call('POST', CHAT, 'alice', { message: en010.input });
    expect(chat.body.status).toBe('preview');
    expect(chat.body.draft).toMatchObject({
      kind: 'delete',
      transactions: [],
      transfer: null,
      target: { id: latest, amountMinor: 12_000, currency: 'KHR', categoryKey: 'food' },
    });
    expect(chat.body.message.text).toBe(
      'តើលុបប្រតិបត្តិការនេះមែនទេ?\n• ចំណាយ ១២,០០០ ៛ (អាហារ) ២០២៦-១២-១៧',
    );
    expect((await row(latest))!.deleted_at).toBeNull();

    const id = chat.body.draft.id;
    const confirm = await client.call('POST', CONFIRM, 'alice', { draftId: id, locale: 'en' });
    expect(confirm.body).toMatchObject({
      replayed: false,
      transactionIds: [latest],
      message: { text: 'Deleted the 12,000 ៛ transaction.' },
    });
    expect((await row(latest))!.deleted_at).not.toBeNull();
    const replay = await client.call('POST', CONFIRM, 'alice', { draftId: id });
    expect(replay.body).toMatchObject({
      replayed: true,
      transactionIds: [latest],
      message: { text: 'បានលុបប្រតិបត្តិការ ១២,០០០ ៛។' },
    });
    const list = await client.call('GET', '/api/v1/transactions', 'alice');
    expect(list.body.items.map((t: { amountMinor: number }) => t.amountMinor)).toEqual([5_000]);
  });

  it("only the caller's transactions: no own rows → plain answer, others' untouched", async () => {
    const bobs = await addTx('bob', 9_000);
    const chat = await client.call('POST', CHAT, 'alice', { message: en010.input, locale: 'en' });
    expect(chat.body.status).toBe('answer');
    expect(chat.body.message.text).toBe("You don't have any transactions yet.");
    expect(await countRows('assistant_drafts')).toBe(0);

    await addTx('alice', 1_000);
    const draft = (await client.call('POST', CHAT, 'alice', { message: en010.input })).body.draft;
    expect((await client.call('POST', CONFIRM, 'bob', { draftId: draft.id })).status).toBe(404);
    expect((await row(bobs))!.deleted_at).toBeNull();
  });

  it('edited after the preview → 409 EDIT_CONFLICT; deleted meanwhile → 404; draft stays pending', async () => {
    const latest = await addTx('alice', 12_000);
    const draft = (await client.call('POST', CHAT, 'alice', { message: en010.input })).body.draft;
    await client.call('PATCH', `/api/v1/transactions/${latest}`, 'alice', { amountMinor: 13_000 });
    const conflict = await client.call('POST', CONFIRM, 'alice', { draftId: draft.id });
    expect([conflict.status, conflict.body.error.code]).toEqual([409, 'EDIT_CONFLICT']);
    expect((await row(latest))!.deleted_at).toBeNull();

    const next = (await client.call('POST', CHAT, 'alice', { message: en010.input })).body.draft;
    await client.call('DELETE', `/api/v1/transactions/${latest}`, 'alice');
    const gone = await client.call('POST', CONFIRM, 'alice', { draftId: next.id });
    expect([gone.status, gone.body.error.code]).toEqual([404, 'TRANSACTION_NOT_FOUND']);
    const status = await env.DB.prepare('SELECT status FROM assistant_drafts WHERE id = ?')
      .bind(next.id)
      .first();
    expect(status).toEqual({ status: 'pending' });
  });

  it('transfer legs are never the target', async () => {
    const older = await addTx('alice', 3_000);
    await env.DB.prepare(
      "INSERT INTO wallets (id, user_id, name, currency) VALUES ('alice_khr2', 'alice', 'Wing', 'KHR')",
    ).run();
    await client.call('POST', '/api/v1/transfers', 'alice', {
      clientId: crypto.randomUUID(),
      fromWalletId: 'alice_cash',
      toWalletId: 'alice_khr2',
      amountMinor: 1_000,
      currency: 'KHR',
    });
    const chat = await client.call('POST', CHAT, 'alice', { message: en010.input });
    expect(chat.body.draft.target.id).toBe(older);
  });
});

describe('UPDATE_TRANSACTION via the assistant (LM-054)', () => {
  it('previews before/after; confirm changes only the amount (category, date, note kept)', async () => {
    const latest = await addTx('alice', 12_000);
    const c = makeClient(updateModel('15000 riel'));
    const chat = await c.call('POST', CHAT, 'alice', {
      message: 'Change my last transaction to 15000 riel',
      locale: 'en',
    });
    expect(chat.body.status).toBe('preview');
    expect(chat.body.draft.kind).toBe('update');
    expect(chat.body.message.text).toBe(
      'Update this transaction?\n• Before: Expense 12,000 ៛ (Food) 2026-12-17\n• After: Expense 15,000 ៛ (Food) 2026-12-17',
    );
    expect((await row(latest))!.amount_minor).toBe(12_000);

    const confirm = await c.call('POST', CONFIRM, 'alice', { draftId: chat.body.draft.id });
    expect(confirm.body.message.text).toBe('បានកែប្រែប្រតិបត្តិការ។ ចំនួនថ្មី ១៥,០០០ ៛។');
    expect(await row(latest)).toEqual({
      amount_minor: 15_000,
      category_id: 'cat_food',
      local_date: '2026-12-17',
      note: 'បាយថ្ងៃត្រង់',
      deleted_at: null,
    });
  });

  it('a named category changes too', async () => {
    const latest = await addTx('alice', 12_000);
    const c = makeClient(updateModel('8000 រៀល', 'drinks'));
    const chat = await c.call('POST', CHAT, 'alice', { message: 'កែចុងក្រោយទៅ 8000 រៀល កាហ្វេ' });
    await c.call('POST', CONFIRM, 'alice', { draftId: chat.body.draft.id });
    expect(await row(latest)).toMatchObject({ amount_minor: 8_000, category_id: 'cat_drinks' });
  });

  it('a different currency → CURRENCY_MISMATCH; no currency → MISSING_CURRENCY; nothing changes', async () => {
    const latest = await addTx('alice', 12_000);
    const usd = await makeClient(updateModel('$5')).call('POST', CHAT, 'alice', {
      message: 'change my last one to $5',
    });
    expect(usd.body.clarification.reasons).toEqual(['CURRENCY_MISMATCH']);
    const bare = await makeClient(updateModel('5000')).call('POST', CHAT, 'alice', {
      message: 'change my last one to 5000',
    });
    expect(bare.body.clarification.reasons).toEqual(['MISSING_CURRENCY']);
    expect(await countRows('assistant_drafts')).toBe(0);
    expect((await row(latest))!.amount_minor).toBe(12_000);
  });
});
