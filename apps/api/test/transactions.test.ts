import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { FIXTURES } from '../src/ai/providers/mock.provider';
import { countRows, makeClient, resetData, seedUser, TODAY, tokenFor } from './helpers';

const TX = '/api/v1/transactions';
type Item = {
  id: string;
  clientId: string | null;
  walletId: string;
  type: string;
  amountMinor: number;
  currency: string;
  categoryKey: string | null;
  localDate: string;
  note: string | null;
  source: string;
  updatedAt: number | null;
};
type Page = { items: Item[]; nextCursor: string | null };
type Body = Item & Page & { error?: { code: string; message: string } } & Record<string, unknown>;

const client = makeClient();
async function call(method: string, path: string, user: string, body?: unknown) {
  const headers: Record<string, string> = { authorization: `Bearer ${await tokenFor(user)}` };
  if (body !== undefined) headers['content-type'] = 'application/json';
  const res = await client.request(path, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await res.text();
  return { status: res.status, body: (text ? JSON.parse(text) : null) as Body };
}

let n = 0;
const uuid = () => crypto.randomUUID();
const expense = (over: Record<string, unknown> = {}) => ({
  clientId: uuid(),
  walletId: 'alice_cash',
  type: 'expense',
  amountMinor: 12000 + n++,
  currency: 'KHR',
  categoryKey: 'food',
  localDate: TODAY,
  ...over,
});
const daily = async (user = 'alice', date = TODAY) =>
  (await call('GET', `/api/v1/analytics/daily?date=${date}`, user)).body;

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('POST /api/v1/transactions', () => {
  it('creates once per clientId: 201, then 200 replay with the same row', async () => {
    const body = expense({ note: 'បាយ' });
    const first = await call('POST', TX, 'alice', body);
    expect(first.status).toBe(201);
    expect(first.body).toMatchObject({
      clientId: body.clientId,
      walletId: 'alice_cash',
      amountMinor: body.amountMinor,
      currency: 'KHR',
      categoryKey: 'food',
      localDate: TODAY,
      note: 'បាយ',
      source: 'manual',
      updatedAt: null,
    });
    const again = await call('POST', TX, 'alice', { ...body, amountMinor: 999 });
    expect(again.status).toBe(200);
    expect(again.body).toEqual(first.body);
    expect(await countRows('transactions')).toBe(1);
  });

  it('concurrent creates with one clientId still save one row', async () => {
    const body = expense();
    const results = await Promise.all([1, 2, 3].map(() => call('POST', TX, 'alice', body)));
    expect(new Set(results.map((r) => r.body.id)).size).toBe(1);
    expect(results.map((r) => r.status).sort()).toEqual([200, 200, 201]);
    expect(await countRows('transactions')).toBe(1);
  });

  it('the same clientId from another user is a separate transaction', async () => {
    const body = expense();
    await call('POST', TX, 'alice', body);
    const bob = await call('POST', TX, 'bob', { ...body, walletId: 'bob_cash' });
    expect(bob.status).toBe(201);
    expect(await countRows('transactions')).toBe(2);
  });

  it('currency different from the wallet currency → 409, nothing saved', async () => {
    const res = await call('POST', TX, 'alice', expense({ currency: 'USD', amountMinor: 200 }));
    expect(res.status).toBe(409);
    expect(res.body.error!.code).toBe('CURRENCY_MISMATCH');
    expect(await countRows('transactions')).toBe(0);
  });

  it('amountMinor ≤ 0 or not an integer → 400; above the ceiling → 400', async () => {
    for (const amountMinor of [0, -500, 1.5, '12000']) {
      const res = await call('POST', TX, 'alice', expense({ amountMinor }));
      expect(res.status).toBe(400);
      expect(res.body.error).toEqual({
        code: 'VALIDATION_ERROR',
        message: 'Invalid fields: amountMinor',
      });
    }
    const huge = await call('POST', TX, 'alice', expense({ amountMinor: 4_000_000_001 }));
    expect(huge.body.error!.code).toBe('AMOUNT_TOO_LARGE');
    expect(await countRows('transactions')).toBe(0);
  });

  it("another user's or an archived wallet → 404", async () => {
    expect((await call('POST', TX, 'alice', expense({ walletId: 'bob_cash' }))).status).toBe(404);
    await env.DB.prepare("UPDATE wallets SET archived_at = 1 WHERE id = 'alice_cash'").run();
    expect((await call('POST', TX, 'alice', expense())).status).toBe(404);
    expect(await countRows('transactions')).toBe(0);
  });

  it('rejects a category of the wrong kind, a future date, bad dates and bad clientIds', async () => {
    const cases: Array<[Record<string, unknown>, number, string]> = [
      [{ categoryKey: 'salary' }, 400, 'CATEGORY_MISMATCH'],
      [{ localDate: '2026-12-19' }, 400, 'FUTURE_DATE'],
      [{ localDate: '2026-02-30' }, 400, 'VALIDATION_ERROR'],
      [{ clientId: 'not-a-uuid' }, 400, 'VALIDATION_ERROR'],
      [{ categoryKey: 'nope' }, 400, 'UNKNOWN_CATEGORY'],
      [{ categoryKey: 'Bad Key!' }, 400, 'VALIDATION_ERROR'],
    ];
    for (const [over, status, code] of cases) {
      const res = await call('POST', TX, 'alice', expense(over));
      expect([res.status, res.body.error!.code]).toEqual([status, code]);
    }
  });

  it('saves income into a USD wallet in cents', async () => {
    const res = await call(
      'POST',
      TX,
      'alice',
      expense({
        walletId: 'alice_aba',
        type: 'income',
        currency: 'USD',
        amountMinor: 50000,
        categoryKey: 'salary',
      }),
    );
    expect(res.status).toBe(201);
    expect(await daily()).toMatchObject({ income: { USD: 50000, KHR: 0 } });
  });
});

describe('GET /api/v1/transactions', () => {
  it('paginates newest first by cursor with no gaps or repeats, scoped to the caller', async () => {
    const dates = ['2026-12-14', '2026-12-15', '2026-12-16', '2026-12-17', TODAY];
    for (const localDate of dates) await call('POST', TX, 'alice', expense({ localDate }));
    await call('POST', TX, 'bob', expense({ walletId: 'bob_cash' }));

    const seen: string[] = [];
    let cursor: string | null = null;
    let pages = 0;
    do {
      const q: string = cursor ? `&cursor=${cursor}` : '';
      const { status, body } = await call('GET', `${TX}?limit=2${q}`, 'alice');
      expect(status).toBe(200);
      expect(body.items.length).toBeLessThanOrEqual(2);
      seen.push(...body.items.map((i) => i.localDate));
      cursor = body.nextCursor;
      pages++;
    } while (cursor);
    expect(pages).toBe(3);
    expect(seen).toEqual([...dates].reverse());

    const bob = await call('GET', TX, 'bob');
    expect(bob.body.items).toHaveLength(1);
    expect(bob.body.items[0]!.walletId).toBe('bob_cash');
  });

  it('breaks ties on the same instant by id: limit=1 walks every same-day row once', async () => {
    // Past dates are stored at local noon, so these four rows share one occurred_at.
    const ids: string[] = [];
    for (let i = 0; i < 4; i++)
      ids.push((await call('POST', TX, 'alice', expense({ localDate: '2026-12-10' }))).body.id);
    const seen: string[] = [];
    let cursor: string | null = null;
    do {
      const q: string = cursor ? `&cursor=${cursor}` : '';
      const { body } = await call('GET', `${TX}?limit=1${q}`, 'alice');
      seen.push(...body.items.map((i) => i.id));
      cursor = body.nextCursor;
    } while (cursor);
    expect(seen).toEqual([...ids].sort().reverse());
  });

  it('filters by date range, wallet and category', async () => {
    await call('POST', TX, 'alice', expense({ localDate: '2026-12-10' }));
    await call('POST', TX, 'alice', expense({ categoryKey: 'transport' }));
    await call(
      'POST',
      TX,
      'alice',
      expense({ walletId: 'alice_aba', currency: 'USD', amountMinor: 250 }),
    );
    const list = async (q: string) => (await call('GET', `${TX}?${q}`, 'alice')).body.items.length;
    expect(await list('from=2026-12-11')).toBe(2);
    expect(await list('to=2026-12-10')).toBe(1);
    expect(await list('walletId=alice_aba')).toBe(1);
    expect(await list('categoryKey=transport')).toBe(1);
    expect(await list('walletId=bob_cash')).toBe(0);
  });

  it('rejects bad cursors, limits and dates with 400', async () => {
    for (const q of ['cursor=%%%', 'cursor=bm9wZQ', 'limit=0', 'limit=101', 'from=2026-13-01']) {
      expect((await call('GET', `${TX}?${q}`, 'alice')).status).toBe(400);
    }
  });

  it('requires authentication', async () => {
    expect((await client.request(TX)).status).toBe(401);
  });
});

describe('PATCH /api/v1/transactions/:id', () => {
  it('edits fields, sets updatedAt, and summaries follow', async () => {
    const { body: created } = await call('POST', TX, 'alice', expense({ amountMinor: 12000 }));
    const res = await call('PATCH', `${TX}/${created.id}`, 'alice', {
      amountMinor: 15000,
      note: 'កាហ្វេ',
    });
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({
      amountMinor: 15000,
      note: 'កាហ្វេ',
      clientId: created.clientId,
    });
    expect(res.body.updatedAt).toEqual(expect.any(Number));
    expect(await daily()).toMatchObject({ expense: { KHR: 15000, USD: 0 }, count: 1 });

    const moved = await call('PATCH', `${TX}/${created.id}`, 'alice', { localDate: '2026-12-01' });
    expect(moved.body.localDate).toBe('2026-12-01');
    expect(await daily()).toMatchObject({ count: 0 });
  });

  it('moving to a wallet of another currency needs the matching currency', async () => {
    const { body: created } = await call('POST', TX, 'alice', expense());
    const path = `${TX}/${created.id}`;
    expect((await call('PATCH', path, 'alice', { walletId: 'alice_aba' })).status).toBe(409);
    expect((await call('PATCH', path, 'alice', { currency: 'USD' })).status).toBe(409);
    const ok = await call('PATCH', path, 'alice', {
      walletId: 'alice_aba',
      currency: 'USD',
      amountMinor: 300,
    });
    expect(ok.status).toBe(200);
    expect(ok.body).toMatchObject({ walletId: 'alice_aba', currency: 'USD', amountMinor: 300 });
  });

  it('a transaction in an archived wallet can still be edited, but not moved into one', async () => {
    const { body: created } = await call('POST', TX, 'alice', expense());
    await env.DB.prepare("UPDATE wallets SET archived_at = 1 WHERE id = 'alice_cash'").run();
    const res = await call('PATCH', `${TX}/${created.id}`, 'alice', { note: 'ថ្លៃបាយ' });
    expect(res.status).toBe(200);
    expect(res.body.note).toBe('ថ្លៃបាយ');

    const { body: usd } = await call(
      'POST',
      TX,
      'alice',
      expense({ walletId: 'alice_aba', currency: 'USD', amountMinor: 100 }),
    );
    const move = await call('PATCH', `${TX}/${usd.id}`, 'alice', {
      walletId: 'alice_cash',
      currency: 'KHR',
      amountMinor: 4000,
    });
    expect(move.status).toBe(404);
  });

  it('a blank note is stored as no note', async () => {
    const { body } = await call('POST', TX, 'alice', expense({ note: '   ' }));
    expect(body.note).toBeNull();
  });

  it('rejects invalid edits and other users', async () => {
    const { body: created } = await call('POST', TX, 'alice', expense());
    const path = `${TX}/${created.id}`;
    expect((await call('PATCH', path, 'alice', {})).status).toBe(400);
    expect((await call('PATCH', path, 'alice', { amountMinor: 0 })).status).toBe(400);
    expect((await call('PATCH', path, 'alice', { type: 'income' })).body.error!.code).toBe(
      'CATEGORY_MISMATCH',
    );
    expect((await call('PATCH', path, 'alice', { walletId: 'bob_cash' })).status).toBe(404);
    expect((await call('PATCH', path, 'bob', { amountMinor: 1 })).status).toBe(404);
    expect((await call('PATCH', `${TX}/tx_missing`, 'alice', { amountMinor: 1 })).status).toBe(404);
    // Nothing changed.
    expect((await call('GET', TX, 'alice')).body.items[0]).toMatchObject({
      amountMinor: created.amountMinor,
      updatedAt: null,
    });
  });
});

describe('DELETE /api/v1/transactions/:id', () => {
  it('sets deleted_at and drops it from lists, daily totals and balances', async () => {
    const { body: keep } = await call('POST', TX, 'alice', expense({ amountMinor: 1000 }));
    const { body: drop } = await call('POST', TX, 'alice', expense({ amountMinor: 5000 }));
    expect(await daily()).toMatchObject({ expense: { KHR: 6000 }, count: 2 });

    const res = await call('DELETE', `${TX}/${drop.id}`, 'alice');
    expect(res.status).toBe(204);
    const row = await env.DB.prepare('SELECT deleted_at FROM transactions WHERE id = ?')
      .bind(drop.id)
      .first<{ deleted_at: number | null }>();
    expect(row!.deleted_at).toEqual(expect.any(Number));

    expect((await call('GET', TX, 'alice')).body.items.map((i) => i.id)).toEqual([keep.id]);
    expect(await daily()).toMatchObject({ expense: { KHR: 1000 }, count: 1 });
    const balance = await call('POST', '/api/v1/assistant/chat', 'alice', {
      message: "What's my balance?",
      locale: 'en',
    });
    // alice_cash opens at 100,000 riel; only the kept 1,000 riel expense counts.
    expect(JSON.stringify(balance.body.data)).toContain('"balanceMinor":99000');
  });

  it('is 404 for another user, a missing id, a repeat delete; deleted rows cannot be edited', async () => {
    const body = expense();
    const { body: created } = await call('POST', TX, 'alice', body);
    const path = `${TX}/${created.id}`;
    expect((await call('DELETE', path, 'bob')).status).toBe(404);
    expect((await call('DELETE', path, 'alice')).status).toBe(204);
    expect((await call('DELETE', path, 'alice')).status).toBe(404);
    expect((await call('PATCH', path, 'alice', { amountMinor: 1 })).status).toBe(404);
    // Re-posting the deleted row's clientId does not resurrect it.
    expect((await call('POST', TX, 'alice', body)).status).toBe(404);
    expect(await countRows('transactions')).toBe(1);
  });
});

describe('assistant confirm replay after edits (KI-12)', () => {
  it('a replayed confirm reports what was confirmed, even after a delete', async () => {
    const input = FIXTURES.find((f) => f.id === 'en-001')!.input;
    const chat = await call('POST', '/api/v1/assistant/chat', 'alice', { message: input });
    const draftId = (chat.body.draft as { id: string }).id;
    const first = await call('POST', '/api/v1/assistant/confirm', 'alice', { draftId });
    const [txId] = first.body.transactionIds as string[];
    expect((await call('DELETE', `${TX}/${txId}`, 'alice')).status).toBe(204);
    const replay = await call('POST', '/api/v1/assistant/confirm', 'alice', { draftId });
    expect(replay.body.replayed).toBe(true);
    expect(replay.body.message).toEqual(first.body.message);
    expect(replay.body.transactionIds).toEqual(first.body.transactionIds);
  });
});
