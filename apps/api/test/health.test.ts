import { env } from 'cloudflare:test';
import { describe, expect, it } from 'vitest';
import { SYSTEM_CATEGORIES } from '../src/db/system-categories';
import { makeClient } from './helpers';

describe('GET /health', () => {
  it('reports ok with a working local D1', async () => {
    const res = await makeClient().request('/health');
    expect(res.status).toBe(200);
    expect(await res.json()).toMatchObject({
      status: 'ok',
      service: 'luymate-api',
      database: 'ok',
      ai: { enabled: true, provider: 'mock' },
    });
  });

  it('serves the OpenAPI document', async () => {
    const res = await makeClient().request('/openapi.json');
    const doc = (await res.json()) as { paths: Record<string, unknown> };
    expect(Object.keys(doc.paths)).toEqual(
      expect.arrayContaining(['/health', '/api/v1/assistant/chat', '/api/v1/assistant/confirm']),
    );
  });

  it('returns 500 CONFIG_INVALID without leaking values when config is bad', async () => {
    const res = await makeClient(undefined, { JWT_SECRET: 'too-short' }).request('/health');
    expect(res.status).toBe(500);
    const text = await res.text();
    expect(text).toContain('CONFIG_INVALID');
    expect(text).not.toContain('too-short');
  });
});

describe('migrations', () => {
  it('seed the same system categories the code expects', async () => {
    const { results } = await env.DB.prepare(
      'SELECT key FROM categories WHERE user_id IS NULL ORDER BY key',
    ).all<{ key: string }>();
    expect(results.map((r) => r.key)).toEqual(SYSTEM_CATEGORIES.map((c) => c.key).sort());
  });

  it('reject non-positive amounts at the database level', async () => {
    await env.DB.prepare("INSERT INTO users (id) VALUES ('u_chk')").run();
    await env.DB.prepare(
      "INSERT INTO wallets (id, user_id, name, currency) VALUES ('w_chk', 'u_chk', 'W', 'USD')",
    ).run();
    const insert = env.DB.prepare(
      "INSERT INTO transactions (id, user_id, wallet_id, type, amount_minor, currency, occurred_at, local_date, source) VALUES ('t1', 'u_chk', 'w_chk', 'expense', 0, 'USD', 0, '2026-01-01', 'manual')",
    );
    await expect(insert.run()).rejects.toThrow();
  });
});
