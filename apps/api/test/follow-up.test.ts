import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { FIXTURES, MockProvider } from '../src/ai/providers/mock.provider';
import { isBareMoneyAnswer } from '../src/lib/khmer-number';
import { makeClient, NOW, resetData, seedUser, TODAY } from './helpers';

const CHAT = '/api/v1/assistant/chat';
const fixture = (id: string) => FIXTURES.find((f) => f.id === id)!;

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('clarification follow-up (LM-053)', () => {
  it("'ថ្ងៃនេះចាយ ៥០០០ ទិញនំ' → MISSING_CURRENCY, then 'រៀល' → 5000 KHR preview without a model call", async () => {
    const provider = new MockProvider();
    const client = makeClient(provider);
    const first = await client.call('POST', CHAT, 'alice', { message: fixture('km-010').input });
    expect(first.body.status).toBe('clarification');
    expect(first.body.clarification.reasons).toEqual(['MISSING_CURRENCY']);
    expect(provider.calls.understand).toBe(1);

    const reply = await client.call('POST', CHAT, 'alice', { message: 'រៀល' });
    expect(reply.body.status).toBe('preview');
    expect(reply.body.draft.transactions).toEqual([
      expect.objectContaining({
        type: 'expense',
        amountMinor: 5000,
        currency: 'KHR',
        categoryKey: 'food',
        walletId: 'alice_cash',
        localDate: TODAY,
      }),
    ]);
    expect(reply.body.message.text).toContain('៥,០០០ ៛');
    expect(provider.calls.understand).toBe(1);
    // The context is consumed: a second "រៀល" goes to the model (and is not understood).
    const again = await client.call('POST', CHAT, 'alice', { message: 'រៀល' });
    expect(again.body.status).toBe('clarification');
    expect(provider.calls.understand).toBe(2);
  });

  it("English: '20000 on groceries' then 'dollars' → $20,000.00 in the USD wallet", async () => {
    const client = makeClient();
    await client.call('POST', CHAT, 'alice', { message: fixture('en-007').input, locale: 'en' });
    const reply = await client.call('POST', CHAT, 'alice', { message: 'dollars', locale: 'en' });
    expect(reply.body.draft.transactions[0]).toMatchObject({
      amountMinor: 2_000_000,
      currency: 'USD',
      walletId: 'alice_aba',
      categoryKey: 'shopping',
    });
  });

  it('MISSING_AMOUNT then a bare Khmer amount with currency → preview', async () => {
    const client = makeClient();
    const first = await client.call('POST', CHAT, 'alice', { message: fixture('km-011').input });
    expect(first.body.clarification.reasons).toEqual(['MISSING_AMOUNT']);
    const reply = await client.call('POST', CHAT, 'alice', { message: '១ម៉ឺនរៀល' });
    expect(reply.body.draft.transactions[0]).toMatchObject({
      amountMinor: 10_000,
      currency: 'KHR',
    });
  });

  it('stores only validated fields, never the words', async () => {
    await makeClient().call('POST', CHAT, 'alice', { message: fixture('km-010').input });
    const row = await env.DB.prepare('SELECT * FROM assistant_contexts').first<{
      payload: string;
      expires_at: number;
    }>();
    expect(JSON.parse(row!.payload)).toEqual({
      intent: 'CREATE_EXPENSE',
      items: [
        {
          type: 'expense',
          amount: '5000',
          currency: null,
          categoryKey: 'food',
          dayOffset: 0,
          isoDate: null,
        },
      ],
    });
    expect(row!.payload).not.toContain('នំ');
    expect(row!.expires_at).toBe(NOW + 10 * 60 * 1000);
  });

  it('another user never uses the context', async () => {
    const client = makeClient();
    await client.call('POST', CHAT, 'alice', { message: fixture('km-010').input });
    const bob = await client.call('POST', CHAT, 'bob', { message: 'រៀល' });
    expect(bob.body.status).toBe('clarification');
    expect(bob.body.draft).toBeNull();
  });

  it('an expired context is never used', async () => {
    await makeClient().call('POST', CHAT, 'alice', { message: fixture('km-010').input });
    const later = makeClient(new MockProvider(), {}, NOW + 10 * 60 * 1000 + 1);
    const reply = await later.call('POST', CHAT, 'alice', { message: 'រៀល' });
    expect(reply.body.status).toBe('clarification');
  });

  it('a new full request replaces the context instead of answering it', async () => {
    const client = makeClient();
    await client.call('POST', CHAT, 'alice', { message: fixture('km-010').input });
    const next = await client.call('POST', CHAT, 'alice', { message: fixture('km-001').input });
    expect(next.body.draft.transactions[0].amountMinor).toBe(12_000);
    const reply = await client.call('POST', CHAT, 'alice', { message: 'ដុល្លារ' });
    expect(reply.body.status).toBe('clarification');
  });

  it('an ambiguous amount is not kept for follow-up', async () => {
    const client = makeClient();
    await client.call('POST', CHAT, 'alice', { message: fixture('en-008').input });
    expect((await env.DB.prepare('SELECT count(*) AS n FROM assistant_contexts').first())!.n).toBe(
      0,
    );
  });
});

describe('isBareMoneyAnswer', () => {
  it.each([
    'រៀល',
    'riel',
    'Riels',
    '$',
    'ដុល្លារ',
    'USD',
    '៥០០០',
    '5000 រៀល',
    'ជារៀល',
    "it's dollars",
    '៣ម៉ឺន',
  ])('%s is a bare answer', (text) => expect(isBareMoneyAnswer(text)).toBe(true));
  it.each(['ថ្ងៃនេះចាយ ៥០០០ ទិញនំ', 'hello', 'coffee 2 dollars', 'ខ្ញុំនៅសល់លុយប៉ុន្មាន?', ''])(
    '%s is not',
    (text) => expect(isBareMoneyAnswer(text)).toBe(false),
  );
});
