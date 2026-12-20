import { beforeEach, describe, expect, it } from 'vitest';
import { countRows, makeClient, resetData, seedUser } from './helpers';

const G = '/api/v1/savings-goals';
const client = makeClient();
const newGoal = (over: Record<string, unknown> = {}, user = 'alice') =>
  client.call('POST', G, user, { name: 'ម៉ូតូ', currency: 'USD', targetMinor: 100_000, ...over });
const contribute = (goalId: string, over: Record<string, unknown> = {}, user = 'alice') =>
  client.call('POST', `${G}/${goalId}/contributions`, user, {
    clientId: crypto.randomUUID(),
    walletId: 'alice_aba',
    amountMinor: 2_500,
    ...over,
  });

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('savings goals', () => {
  it('creates a goal and tracks progress in minor units; contributions are idempotent', async () => {
    const goal = await newGoal({ targetDate: '2027-06-30' });
    expect(goal.status).toBe(201);
    expect(goal.body).toMatchObject({
      name: 'ម៉ូតូ',
      currency: 'USD',
      targetMinor: 100_000,
      savedMinor: 0,
      remainingMinor: 100_000,
      targetDate: '2027-06-30',
    });
    const clientId = crypto.randomUUID();
    const first = await contribute(goal.body.id, { clientId });
    expect(first.status).toBe(201);
    expect(first.body).toMatchObject({ savedMinor: 2_500, remainingMinor: 97_500 });
    const replay = await contribute(goal.body.id, { clientId, amountMinor: 999 });
    expect(replay.status).toBe(200);
    expect(replay.body.savedMinor).toBe(2_500);
    await contribute(goal.body.id, { amountMinor: 1 });
    const list = await client.call('GET', G, 'alice');
    expect(list.body.goals).toEqual([expect.objectContaining({ savedMinor: 2_501 })]);
    expect(await countRows('savings_contributions')).toBe(2);
  });

  it('contribution currency must match the goal currency → 409', async () => {
    const goal = await newGoal();
    const res = await contribute(goal.body.id, { walletId: 'alice_cash', amountMinor: 10_000 });
    expect([res.status, res.body.error.code]).toEqual([409, 'CURRENCY_MISMATCH']);
    expect(await countRows('savings_contributions')).toBe(0);
  });

  it("another user's goal or wallet → 404; lists are user-scoped", async () => {
    const goal = await newGoal();
    expect((await contribute(goal.body.id, { walletId: 'bob_aba' }, 'bob')).status).toBe(404);
    expect((await contribute(goal.body.id, { walletId: 'bob_aba' })).status).toBe(404);
    expect((await client.call('GET', G, 'bob')).body.goals).toEqual([]);
  });

  it('validation: positive integer amounts, currency, dates', async () => {
    for (const body of [
      { targetMinor: 0 },
      { targetMinor: 1.5 },
      { currency: 'EUR' },
      { targetDate: '2027-02-30' },
      { name: '' },
    ]) {
      expect((await newGoal(body)).status).toBe(400);
    }
    const goal = await newGoal();
    expect((await contribute(goal.body.id, { amountMinor: -1 })).status).toBe(400);
    expect((await contribute(goal.body.id, { localDate: '2026-12-19' })).body.error.code).toBe(
      'FUTURE_DATE',
    );
  });

  it('a wallet with contributions is archived, not deleted', async () => {
    const goal = await newGoal();
    await contribute(goal.body.id);
    const res = await client.call('DELETE', '/api/v1/wallets/alice_aba', 'alice');
    expect(res.body).toEqual({ deleted: false, archived: true });
  });
});
