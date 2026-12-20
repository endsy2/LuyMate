import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { FIXTURES } from '../src/ai/providers/mock.provider';
import { countRows, makeClient, NOW, resetData, seedUser, TODAY } from './helpers';

const client = makeClient();
const fixture = (id: string) => FIXTURES.find((f) => f.id === id)!;
const item = (over: Record<string, unknown> = {}) => ({
  type: 'expense',
  amountMinor: 15_000,
  currency: 'KHR',
  categoryKey: 'food',
  walletId: 'alice_cash',
  localDate: TODAY,
  note: null,
  ...over,
});

async function newDraft(user = 'alice') {
  const res = await client.call('POST', '/api/v1/assistant/chat', user, {
    message: fixture('km-001').input,
  });
  return res.body.draft.id as string;
}
const edit = (id: string, body: unknown, user = 'alice') =>
  client.call('PATCH', `/api/v1/assistant/drafts/${id}`, user, body);

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('PATCH /api/v1/assistant/drafts/:id', () => {
  it('replaces items, marks changed amounts as user-edited, returns a Khmer preview, saves nothing', async () => {
    const id = await newDraft();
    const res = await edit(id, { transactions: [item({ categoryKey: 'drinks' })] });
    expect(res.status).toBe(200);
    expect(res.body.id).toBe(id);
    expect(res.body.expiresAt).toBe(NOW + 15 * 60 * 1000);
    expect(res.body.transactions).toEqual([item({ categoryKey: 'drinks', amountSource: 'user' })]);
    expect(res.body.message).toEqual({
      text: 'សូមពិនិត្យ និងបញ្ជាក់៖\n• ចំណាយ ១៥,០០០ ៛ (ភេសជ្ជៈ) ថ្ងៃនេះ',
      locale: 'km',
    });
    expect(await countRows('transactions')).toBe(0);

    // Unchanged amount keeps its original source; English preview on request.
    const again = await edit(id, { transactions: [item()], locale: 'en' });
    expect(again.body.transactions[0].amountSource).toBe('user');
    const fresh = await newDraft();
    const same = await edit(fresh, { transactions: [item({ amountMinor: 12_000 })], locale: 'en' });
    expect(same.body.transactions[0].amountSource).toBe('text');
    expect(same.body.message.text).toBe(
      'Please review and confirm:\n• Expense 12,000 ៛ (Food) today',
    );
  });

  it('confirm saves the edited items', async () => {
    const id = await newDraft();
    await edit(id, {
      transactions: [item(), item({ walletId: 'alice_aba', currency: 'USD', amountMinor: 250 })],
    });
    const res = await client.call('POST', '/api/v1/assistant/confirm', 'alice', { draftId: id });
    expect(res.body.transactionIds).toEqual([`${id}_0`, `${id}_1`]);
    const rows = await env.DB.prepare(
      'SELECT amount_minor, currency FROM transactions ORDER BY id',
    ).all();
    expect(rows.results).toEqual([
      { amount_minor: 15_000, currency: 'KHR' },
      { amount_minor: 250, currency: 'USD' },
    ]);
  });

  it("accepts the caller's custom category and saves it on confirm; another user's key → 400", async () => {
    await client.call('POST', '/api/v1/categories', 'alice', {
      kind: 'expense',
      nameKm: 'កាហ្វេ',
      nameEn: 'Coffee',
    });
    const id = await newDraft();
    expect((await edit(id, { transactions: [item({ categoryKey: 'c_coffee' })] })).status).toBe(
      200,
    );
    await client.call('POST', '/api/v1/assistant/confirm', 'alice', { draftId: id });
    const row = await env.DB.prepare(
      'SELECT c.key, c.user_id FROM transactions t JOIN categories c ON c.id = t.category_id',
    ).first();
    expect(row).toEqual({ key: 'c_coffee', user_id: 'alice' });
    const bobs = await newDraft('bob');
    const res = await edit(
      bobs,
      { transactions: [item({ walletId: 'bob_cash', categoryKey: 'c_coffee' })] },
      'bob',
    );
    expect([res.status, res.body.error.code]).toEqual([400, 'UNKNOWN_CATEGORY']);
  });

  it('amount must be positive integer minor units within the ceiling', async () => {
    const id = await newDraft();
    for (const amountMinor of [0, -1, 1.5, '15000']) {
      const res = await edit(id, { transactions: [item({ amountMinor })] });
      expect(res.status).toBe(400);
      expect(res.body.error.code).toBe('VALIDATION_ERROR');
    }
    const huge = await edit(id, { transactions: [item({ amountMinor: 4_000_000_001 })] });
    expect(huge.body.error.code).toBe('AMOUNT_TOO_LARGE');
  });

  it('currency must match the wallet; wallet must be the caller’s and active', async () => {
    const id = await newDraft();
    const mismatch = await edit(id, {
      transactions: [item({ currency: 'USD', amountMinor: 200 })],
    });
    expect([mismatch.status, mismatch.body.error.code]).toEqual([409, 'CURRENCY_MISMATCH']);
    const bobs = await edit(id, { transactions: [item({ walletId: 'bob_cash' })] });
    expect(bobs.status).toBe(404);
    await env.DB.prepare("UPDATE wallets SET archived_at = 1 WHERE id = 'alice_aba'").run();
    const archived = await edit(id, {
      transactions: [item({ walletId: 'alice_aba', currency: 'USD', amountMinor: 200 })],
    });
    expect(archived.status).toBe(404);
  });

  it('category kind, future date, bad date and empty list → 400', async () => {
    const id = await newDraft();
    const cases: Array<[unknown, string]> = [
      [[item({ categoryKey: 'salary' })], 'CATEGORY_MISMATCH'],
      [[item({ localDate: '2026-12-19' })], 'FUTURE_DATE'],
      [[item({ localDate: '2026-02-30' })], 'VALIDATION_ERROR'],
      [[], 'VALIDATION_ERROR'],
    ];
    for (const [transactions, code] of cases) {
      const res = await edit(id, { transactions });
      expect([res.status, res.body.error.code]).toEqual([400, code]);
    }
  });

  it('confirmed → 409, expired → 410, another user’s → 404', async () => {
    const id = await newDraft();
    await client.call('POST', '/api/v1/assistant/confirm', 'alice', { draftId: id });
    const confirmed = await edit(id, { transactions: [item()] });
    expect([confirmed.status, confirmed.body.error.code]).toEqual([409, 'DRAFT_ALREADY_CONFIRMED']);

    const other = await newDraft();
    const bob = await edit(other, { transactions: [item({ walletId: 'bob_cash' })] }, 'bob');
    expect([bob.status, bob.body.error.code]).toEqual([404, 'DRAFT_NOT_FOUND']);

    await env.DB.prepare('UPDATE assistant_drafts SET expires_at = ? WHERE id = ?')
      .bind(NOW - 1, other)
      .run();
    const expired = await edit(other, { transactions: [item()] });
    expect([expired.status, expired.body.error.code]).toEqual([410, 'DRAFT_EXPIRED']);
    const payload = await env.DB.prepare('SELECT payload FROM assistant_drafts WHERE id = ?')
      .bind(other)
      .first<{ payload: string }>();
    expect(JSON.parse(payload!.payload)[0].amountMinor).toBe(12_000);
  });
});
