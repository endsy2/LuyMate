import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { makeClient, resetData, seedUser } from './helpers';

const ME = '/api/v1/users/me';
const client = makeClient();

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('GET /api/v1/users/me', () => {
  it("returns only the caller's profile", async () => {
    const res = await client.call('GET', ME, 'alice');
    expect(res.status).toBe(200);
    expect(res.body).toEqual({ id: 'alice', displayName: 'Test alice', locale: 'km' });
    expect((await client.call('GET', ME, 'bob')).body.id).toBe('bob');
  });

  it('401 without token', async () => {
    expect((await client.call('GET', ME, null)).status).toBe(401);
    expect((await client.call('PATCH', ME, null, { locale: 'en' })).status).toBe(401);
  });
});

describe('PATCH /api/v1/users/me', () => {
  it('updates displayName (Khmer) and locale of the caller only', async () => {
    const res = await client.call('PATCH', ME, 'alice', { displayName: ' សុខា ', locale: 'en' });
    expect(res.body).toEqual({ id: 'alice', displayName: 'សុខា', locale: 'en' });
    const bob = await env.DB.prepare(
      "SELECT display_name, locale FROM users WHERE id = 'bob'",
    ).first();
    expect(bob).toEqual({ display_name: 'Test bob', locale: 'km' });
  });

  it('blank displayName clears it', async () => {
    expect((await client.call('PATCH', ME, 'alice', { displayName: '  ' })).body.displayName).toBe(
      null,
    );
  });

  it('locale ∉ {km,en}, displayName > 50 chars, empty body, unknown field → 400', async () => {
    for (const body of [{ locale: 'fr' }, { displayName: 'ក'.repeat(51) }, {}, { id: 'bob' }]) {
      const res = await client.call('PATCH', ME, 'alice', body);
      expect(res.status).toBe(400);
      expect(res.body.error.code).toBe('VALIDATION_ERROR');
    }
    expect((await client.call('PATCH', ME, 'alice', { displayName: 'ក'.repeat(50) })).status).toBe(
      200,
    );
  });
});
