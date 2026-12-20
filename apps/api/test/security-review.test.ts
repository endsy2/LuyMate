import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { FIXTURES, fixtureToModelIntent, MockProvider } from '../src/ai/providers/mock.provider';
import type { ModelIntent } from '../src/ai/schemas/intent.schema';
import { sniffImage } from '../src/ai/services/receipt.service';
import { recordUsage } from '../src/ai/services/usage.service';
import { findMoneySpan } from '../src/lib/khmer-number';
import { createDb } from '../src/db/client';
import { confirmDraft, editDraft } from '../src/modules/assistant/drafts.service';
import { deleteAccount } from '../src/modules/users/users.service';
import { pcmToWav } from '../src/lib/audio';
import { countRows, makeClient, NOW, resetData, seedUser, TODAY, tokenFor } from './helpers';

/** Regressions for the LM-130 security review findings. */
const CHAT = '/api/v1/assistant/chat';
const fixture = (id: string) => FIXTURES.find((f) => f.id === id)!;
const scripted = (intent: ModelIntent) =>
  new MockProvider({ understand: async () => ({ rawText: JSON.stringify(intent), usage: {} }) });
const jpeg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, ...new Array(64).fill(7)]);
const receiptForm = () => {
  const f = new FormData();
  f.append('image', new File([jpeg], 'r.jpg', { type: 'image/jpeg' }));
  return f;
};

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

/** 'ទិញកាហ្វេ' (no amount) but the model invents amount "5". */
const invented: ModelIntent = {
  intent: 'CREATE_EXPENSE',
  confidence: 0.95,
  language: 'km',
  transcript: null,
  transactions: [
    {
      type: 'expense',
      amountText: null,
      amount: '5',
      currency: null,
      categoryKey: 'drinks',
      description: null,
      dayOffset: 0,
      isoDate: null,
      walletHint: null,
    },
  ],
  query: null,
  clarificationNeeded: false,
  injectionSuspected: false,
};

describe('M1: amounts are never taken from the model for text/voice', () => {
  it("'ទិញកាហ្វេ' with a model amount → MISSING_AMOUNT; then 'ដុល្លារ' gives no $5 preview", async () => {
    const client = makeClient(scripted(invented));
    const first = await client.call('POST', CHAT, 'alice', { message: 'ទិញកាហ្វេ' });
    expect(first.body.status).toBe('clarification');
    expect(first.body.clarification.reasons).toContain('MISSING_AMOUNT');
    expect(first.body.draft).toBeNull();

    const reply = await client.call('POST', CHAT, 'alice', { message: 'ដុល្លារ' });
    expect(reply.body.status).not.toBe('preview');
    expect(reply.body.draft).toBeNull();
    expect(await countRows('assistant_drafts')).toBe(0);
  });

  it('a voice transcript without the amount does not use the model amount', async () => {
    const client = makeClient(
      scripted({ ...invented, transcript: 'ទិញកាហ្វេ', currency: 'USD' } as ModelIntent),
    );
    const f = new FormData();
    f.append(
      'audio',
      new File([pcmToWav(new Uint8Array(32_000), 16_000)], 'v.wav', { type: 'audio/wav' }),
    );
    f.append('durationMs', '1000');
    const body = (await (await client.postForm('/api/v1/assistant/voice', 'alice', f)).json()) as {
      status: string;
      clarification: { reasons: string[] };
    };
    expect(body.status).toBe('clarification');
    expect(body.clarification.reasons).toContain('MISSING_AMOUNT');
  });

  it.each([
    ['ថ្ងៃនេះចាយ 15000 រៀល ទិញបាយ', '5000 រៀល', '15000'], // truncated span: still a substring
    ['ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ', '១២០០០ រៀល', '120000'],
  ])('%s: model span and reading disagree → ask, no draft', async (message, amountText, amount) => {
    const intent: ModelIntent = {
      ...invented,
      transactions: [{ ...invented.transactions[0]!, amountText, amount, currency: 'KHR' }],
    };
    const res = await makeClient(scripted(intent)).call('POST', CHAT, 'alice', { message });
    expect(res.body.draft).toBeNull();
    expect(res.body.clarification.reasons).toEqual(['AMBIGUOUS_AMOUNT']);
  });

  it('receipts still work from the printed amount; without a printed currency they ask, never guess', async () => {
    const printed = fixtureToModelIntent(fixture('en-006'));
    const item = { ...invented.transactions[0]!, amount: '4.50', currency: 'USD' as const };
    const send = async (amountText: string | null) => {
      printed.transactions = [{ ...item, amountText }];
      const res = await makeClient(scripted(printed)).postForm(
        '/api/v1/assistant/receipt',
        'alice',
        receiptForm(),
      );
      return (await res.json()) as {
        status: string;
        draft: { transactions: unknown[] } | null;
        clarification: { reasons: string[] } | null;
      };
    };
    const ok = await send('$4.50');
    expect(ok.status).toBe('preview');
    expect(ok.draft!.transactions[0]).toMatchObject({ amountMinor: 450, currency: 'USD' });
    const unclear = await send(null);
    expect(unclear.draft).toBeNull();
    expect(unclear.clarification!.reasons).toEqual(['MISSING_CURRENCY']);
  });
});

describe('S1: the quoted amount must cover whole numbers in the user words', () => {
  it.each([
    ['ចាយ 15000 រៀល', '5000 រៀល'],
    ['ចាយ ១៥០០០ រៀល', '៥០០០ រៀល'],
    ['coffee $1.50', '$1'],
    ['coffee $15', '$1'],
    ['coffee 1,50 dollars', '1'],
    ['ចាយ មួយម៉ឺនពីរពាន់រៀល', 'ពីរពាន់រៀល'],
    ['ចាយ 15 លាន រៀល', '15'],
    ['កាហ្វេ 1 5000 រៀល', '15000 រៀល'],
    ['coffee 2 dollars 50 cents', '2 dollars'],
    ['coffee 2 dollars and 50 cents', '50 cents'],
    ['coffee 2 $ 5000 riel', '$ 5000'],
    ['lunch 15 thousand riel', '15'],
    // N1/N2 (re-check): ranges are not sums, "and a half" is part of the amount.
    ['កាហ្វេ ពីរបីពាន់រៀល', 'បីពាន់រៀល'],
    ['កាហ្វេ ២ដុល្លារកន្លះ', '២ដុល្លារ'],
    ['កាហ្វេ 2 ដុល្លារ និងកន្លះ', '2 ដុល្លារ'],
    ['coffee 2 dollars and a half', '2 dollars'],
    // Re-check F1/F2: tens ranges and digit ranges.
    ['ចាយ ម្ភៃសាមសិបពាន់រៀល', 'សាមសិបពាន់រៀល'],
    ['ចាយ ដប់ម្ភៃពាន់រៀល', 'ម្ភៃពាន់រៀល'],
    ['កាហ្វេ 2-3 ដុល្លារ', '3 ដុល្លារ'],
    ['បាយ 5000-6000 រៀល', '6000 រៀល'],
    ['បាយ 5000 - 6000 រៀល', '5000'],
  ])('%s does not contain %s', (source, span) => {
    expect(findMoneySpan(source, span)).toBeNull();
  });

  it.each([
    ['ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ', '12000 រៀល'],
    ['ចាយ 12 000 រៀល', '12000រៀល'],
    ['ចាយ 12,000រៀល', '12,000 រៀល'],
    ['កាហ្វេមួយ 5000 រៀល', '5000 រៀល'],
    ['ញ៉ាំបាយជាមួយ 5000 រៀល', '5000'],
    ['ចំណាយ ២ ដុល្លារ ៥០ សេន ទិញកាហ្វេ', '២ ដុល្លារ ៥០ សេន'],
    ['I spent $2 on coffee and 8000 riel on lunch', '8000 riel'],
    ['I spent $2 on coffee and 8000 riel on lunch', '$2'],
    ['បាយ 1.5 ម៉ឺនរៀល', '1.5 ម៉ឺនរៀល'],
    ['ម្ហូប 15000 រៀល ទឹក 5000 រៀល', '5000 រៀល'],
    ['កាហ្វេមួយ ប្រាំពាន់រៀល', 'ប្រាំពាន់រៀល'],
    ['បាយ ម្ភៃប្រាំពាន់រៀល', 'ម្ភៃប្រាំពាន់រៀល'],
    ['ថ្ងៃទី 20-12 ចាយ 5000 រៀល', '5000 រៀល'],
  ])('%s contains %s', (source, span) => {
    expect(findMoneySpan(source, span)).not.toBeNull();
  });

  const ask = async (message: string, t: Partial<(typeof invented.transactions)[0]>) => {
    const intent: ModelIntent = {
      ...invented,
      transactions: [{ ...invented.transactions[0]!, ...t }],
    };
    return (await makeClient(scripted(intent)).call('POST', CHAT, 'alice', { message })).body;
  };

  it.each([null, '5000'])(
    'a truncated amount asks even when the model amount is %s',
    async (amount) => {
      const body = await ask('ចាយ 15000 រៀល', { amountText: '5000 រៀល', amount, currency: 'KHR' });
      expect(body.draft).toBeNull();
      expect(body.clarification.reasons).toEqual(['AMBIGUOUS_AMOUNT']);
    },
  );

  it('a quantity never takes the currency of another number', async () => {
    const message = 'នំ 3 តម្លៃ 5000 រៀល';
    const wrong = await ask(message, { amountText: '3', amount: '3', currency: 'KHR' });
    expect(wrong.clarification.reasons).toEqual(['AMBIGUOUS_AMOUNT']);
    const right = await ask(message, { amountText: '5000', amount: '5000', currency: 'KHR' });
    expect(right.draft.transactions[0]).toMatchObject({ amountMinor: 5000, currency: 'KHR' });
  });

  it('"15k riel" asks instead of reading 15 riel', async () => {
    const body = await ask('lunch 15k riel', { amountText: '15k riel', amount: null });
    expect(body.draft).toBeNull();
  });
});

describe('S2: a contradiction is not hidden behind a missing currency', () => {
  it('asks about the amount, and a later "រៀល" does not preview the wrong one', async () => {
    const intent: ModelIntent = {
      ...invented,
      transactions: [{ ...invented.transactions[0]!, amountText: '15000', amount: '150000' }],
    };
    const client = makeClient(scripted(intent));
    const first = await client.call('POST', CHAT, 'alice', { message: 'ចាយ 15000 ទិញបាយ' });
    expect(first.body.clarification.reasons).toEqual(['AMBIGUOUS_AMOUNT']);
    const second = await client.call('POST', CHAT, 'alice', { message: 'រៀល' });
    expect(second.body.draft).toBeNull();
  });

  it('the same amount written differently is not a contradiction', async () => {
    const intent: ModelIntent = {
      ...invented,
      transactions: [
        { ...invented.transactions[0]!, amountText: '$2.5', amount: '2.50', currency: 'USD' },
      ],
    };
    const res = await makeClient(scripted(intent)).call('POST', CHAT, 'alice', {
      message: 'coffee $2.5',
    });
    expect(res.body.draft.transactions[0]).toMatchObject({ amountMinor: 250 });
  });
});

describe('S3/S4', () => {
  it('usage recorded after the account is deleted stays anonymous', async () => {
    const db = createDb(env.DB);
    const entry = {
      kind: 'llm' as const,
      requestType: 'text',
      model: 'm',
      latencyMs: 1,
      success: true,
      today: TODAY,
    };
    await recordUsage(db, { ...entry, userId: 'alice' });
    await recordUsage(db, { ...entry, userId: 'usr_gone' });
    const rows = await env.DB.prepare('SELECT user_id FROM ai_usage ORDER BY user_id').all();
    expect(rows.results).toEqual([{ user_id: 'alice' }, { user_id: 'deleted' }]);
  });

  it('a body that is not valid JSON is the caller’s error, not a 500', async () => {
    const res = await makeClient().request(CHAT, {
      method: 'POST',
      headers: {
        authorization: `Bearer ${await tokenFor('alice')}`,
        'content-type': 'application/json',
      },
      body: '{"message": ',
    });
    expect(res.status).toBe(400);
    expect(await res.json()).toEqual({
      error: { code: 'VALIDATION_ERROR', message: 'Malformed request' },
    });
  });
});

describe('M2: an edit racing a confirm never yields mixed rows', () => {
  const db = () => createDb(env.DB);
  const item = (amountMinor: number) => ({
    type: 'expense' as const,
    amountMinor,
    currency: 'KHR' as const,
    categoryKey: 'food',
    walletId: 'alice_cash',
    localDate: TODAY,
    note: null,
  });
  async function newDraft() {
    const res = await makeClient().call('POST', CHAT, 'alice', {
      message: fixture('km-001').input,
    });
    return res.body.draft.id as string;
  }

  it('edit between confirm read and batch → 409 DRAFT_CHANGED, nothing written; edited version confirms', async () => {
    const id = await newDraft();
    // Simulate the confirm's read happening before the edit: run the edit when the confirm reads.
    const d1 = env.DB;
    let edited = false;
    const racing = new Proxy(d1, {
      get(target, prop, receiver) {
        if (prop === 'batch')
          return async (stmts: D1PreparedStatement[]) => {
            if (!edited) {
              edited = true;
              await editDraft(createDb(d1), 'alice', id, [item(1_000), item(2_000)], NOW);
            }
            return target.batch(stmts);
          };
        const v = Reflect.get(target, prop, receiver);
        return typeof v === 'function' ? v.bind(target) : v;
      },
    });
    await expect(confirmDraft(createDb(racing), 'alice', id, NOW)).rejects.toMatchObject({
      status: 409,
      code: 'DRAFT_CHANGED',
    });
    expect(await countRows('transactions')).toBe(0);
    const row = await env.DB.prepare('SELECT status, version FROM assistant_drafts').first();
    expect(row).toEqual({ status: 'pending', version: 1 });

    const ok = await confirmDraft(db(), 'alice', id, NOW + 1);
    expect(ok.transactionIds).toHaveLength(2);
    const amounts = await env.DB.prepare('SELECT amount_minor FROM transactions ORDER BY id').all();
    expect(amounts.results.map((r) => r.amount_minor)).toEqual([1_000, 2_000]);
  });

  it('confirm then replay stays idempotent; edits after confirm → 409', async () => {
    const id = await newDraft();
    const first = await confirmDraft(db(), 'alice', id, NOW);
    const again = await confirmDraft(db(), 'alice', id, NOW + 5);
    expect(again).toMatchObject({ replayed: true, transactionIds: first.transactionIds });
    expect(await countRows('transactions')).toBe(1);
    await expect(editDraft(db(), 'alice', id, [item(1)], NOW)).rejects.toMatchObject({
      status: 409,
    });
  });

  it('two concurrent confirms of the same version write the rows once', async () => {
    const id = await newDraft();
    const [a, b] = await Promise.all([
      confirmDraft(db(), 'alice', id, NOW),
      confirmDraft(db(), 'alice', id, NOW),
    ]);
    expect(a.transactionIds).toEqual(b.transactionIds);
    expect(await countRows('transactions')).toBe(1);
  });
});

describe('L1: account deletion with a late receipt row', () => {
  it('a receipt inserted after the R2 sweep does not break deletion (row + object removed)', async () => {
    const bucket = env.RECEIPTS;
    const d1 = env.DB;
    let injected = false;
    // Inject the late receipt right before the batch, after deleteUserReceipts already ran.
    const racing = new Proxy(d1, {
      get(target, prop, receiver) {
        if (prop === 'batch')
          return async (stmts: D1PreparedStatement[]) => {
            if (!injected) {
              injected = true;
              await bucket.put('receipts/alice/late', jpeg);
              await d1
                .prepare(
                  "INSERT INTO receipts (id, user_id, r2_key, mime, size_bytes, consent_at, retention_until) VALUES ('late', 'alice', 'receipts/alice/late', 'image/jpeg', 68, 1, 9999999999999)",
                )
                .run();
            }
            return target.batch(stmts);
          };
        const v = Reflect.get(target, prop, receiver);
        return typeof v === 'function' ? v.bind(target) : v;
      },
    });
    await deleteAccount(createDb(racing), bucket, 'alice');
    expect(await countRows('receipts')).toBe(0);
    expect((await bucket.list({ prefix: 'receipts/alice/' })).objects).toHaveLength(0);
    expect(await d1.prepare("SELECT id FROM users WHERE id = 'alice'").first()).toBeNull();
  });
});

describe('L2: JSON body limit', () => {
  it('a JSON body over 64 KB → 413; voice/receipt keep their own limits', async () => {
    const client = makeClient();
    const big = await client.call('POST', CHAT, 'alice', { message: 'x'.repeat(70 * 1024) });
    expect(big.status).toBe(413);
    expect(big.body.error.code).toBe('PAYLOAD_TOO_LARGE');
    const patch = await client.call('PATCH', '/api/v1/users/me', 'alice', {
      displayName: 'a'.repeat(70 * 1024),
    });
    expect(patch.status).toBe(413);
    // A 100 KB receipt is above 64 KB but within the receipt limit.
    const f = new FormData();
    const large = new Uint8Array(100 * 1024);
    large.set(jpeg);
    f.append('image', new File([large], 'r.jpg', { type: 'image/jpeg' }));
    expect((await client.postForm('/api/v1/assistant/receipt', 'alice', f)).status).toBe(200);
  });
});

describe('L4: PNG sniffing', () => {
  const sig = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  it('needs the full 8-byte signature', () => {
    expect(sniffImage(new Uint8Array([...sig, 0, 0, 0, 0]))).toBe('image/png');
    expect(
      sniffImage(new Uint8Array([0x00, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0])),
    ).toBeNull();
    expect(sniffImage(new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0, 0, 0, 0, 0, 0, 0, 0]))).toBeNull();
  });
});

describe('cross-user isolation (remaining slice endpoints)', () => {
  it("POST /assistant/voice never picks another user's wallet", async () => {
    // Bob has an extra KHR wallet; alice's draft must use alice_cash only.
    await env.DB.prepare(
      "INSERT INTO wallets (id, user_id, name, currency, opening_balance_minor) VALUES ('bob_wing', 'bob', 'Wing', 'KHR', 0)",
    ).run();
    const f = new FormData();
    f.append(
      'audio',
      new File([pcmToWav(new Uint8Array(32_000), 16_000)], 'v.wav', { type: 'audio/wav' }),
    );
    f.append('durationMs', '1000');
    const body = (await (
      await makeClient().postForm('/api/v1/assistant/voice', 'alice', f)
    ).json()) as {
      status: string;
      draft: { transactions: Array<{ walletId: string }> };
    };
    expect(body.status).toBe('preview');
    expect(body.draft.transactions.map((t) => t.walletId)).toEqual(['alice_cash']);
  });

  it("POST /assistant/receipt uses only the caller's wallet", async () => {
    const res = await makeClient().postForm('/api/v1/assistant/receipt', 'bob', receiptForm());
    const body = (await res.json()) as { draft: { transactions: Array<{ walletId: string }> } };
    expect(body.draft.transactions.map((t) => t.walletId)).toEqual(['bob_aba']);
  });

  it("GET /analytics/monthly and /compare exclude another user's data", async () => {
    const client = makeClient();
    const add = (user: string, localDate: string, amountMinor: number) =>
      client.call('POST', '/api/v1/transactions', user, {
        clientId: crypto.randomUUID(),
        walletId: `${user}_cash`,
        type: 'expense',
        amountMinor,
        currency: 'KHR',
        categoryKey: 'food',
        localDate,
      });
    await add('alice', '2026-12-05', 1_000);
    await add('bob', '2026-12-05', 70_000);
    await add('bob', '2026-11-05', 80_000);
    const monthly = await client.call('GET', '/api/v1/analytics/monthly', 'alice');
    expect(monthly.body.expense).toEqual({ USD: 0, KHR: 1_000 });
    expect(monthly.body.count).toBe(1);
    const compare = await client.call('GET', '/api/v1/analytics/compare', 'alice');
    expect(compare.body.current.expense).toEqual({ USD: 0, KHR: 1_000 });
    expect(compare.body.comparison.expense).toEqual({ USD: 0, KHR: 0 });
  });

  it("PUT /budgets with another user's custom categoryKey → 400, nothing created", async () => {
    const client = makeClient();
    const cat = await client.call('POST', '/api/v1/categories', 'bob', {
      kind: 'expense',
      nameKm: 'អាហារតាមផ្លូវ',
      nameEn: 'Street food',
    });
    expect(cat.status).toBe(201);
    const res = await client.call('PUT', '/api/v1/budgets', 'alice', {
      categoryKey: cat.body.key,
      currency: 'KHR',
      month: '2026-12',
      limitMinor: 100_000,
    });
    expect(res.status).toBe(400);
    expect(await countRows('budgets')).toBe(0);
  });
});
