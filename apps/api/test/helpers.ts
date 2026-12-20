import { env } from 'cloudflare:test';
import { sign } from 'hono/jwt';
import { createApp } from '../src/app';
import type { AiProvider } from '../src/ai/providers/ai-provider';
import { MockProvider } from '../src/ai/providers/mock.provider';

/** 2026-12-18 10:00 in Asia/Phnom_Penh. */
export const NOW = Date.UTC(2026, 11, 18, 3, 0, 0);
export const TODAY = '2026-12-18';

export async function tokenFor(sub: string, secret = env.JWT_SECRET as string) {
  const iat = Math.floor(NOW / 1000);
  return sign(
    { sub, iat, exp: Math.floor(Date.now() / 1000) + 3600, typ: 'access' },
    secret,
    'HS256',
  );
}

export async function seedUser(id: string) {
  await env.DB.batch([
    env.DB.prepare('INSERT INTO users (id, display_name) VALUES (?, ?)').bind(id, `Test ${id}`),
    env.DB.prepare(
      'INSERT INTO wallets (id, user_id, name, currency, opening_balance_minor) VALUES (?, ?, ?, ?, ?)',
    ).bind(`${id}_cash`, id, 'Cash', 'KHR', 100_000),
    env.DB.prepare(
      'INSERT INTO wallets (id, user_id, name, currency, opening_balance_minor) VALUES (?, ?, ?, ?, ?)',
    ).bind(`${id}_aba`, id, 'ABA', 'USD', 10_000),
  ]);
}

export function makeClient(
  provider: AiProvider = new MockProvider(),
  envOverrides: Record<string, string> = {},
  now = NOW,
) {
  const app = createApp({ provider: () => provider, now: () => now });
  const testEnv = { ...env, ...envOverrides };
  return {
    provider,
    request: (path: string, init: RequestInit = {}) => app.request(path, init, testEnv),
    async post(path: string, userId: string | null, body: unknown) {
      const headers: Record<string, string> = { 'content-type': 'application/json' };
      if (userId) headers.authorization = `Bearer ${await tokenFor(userId)}`;
      return app.request(path, { method: 'POST', headers, body: JSON.stringify(body) }, testEnv);
    },
    /** JSON request as `userId`; returns status and parsed body (null for empty bodies). */
    // eslint-disable-next-line @typescript-eslint/no-explicit-any -- test convenience
    async call<T = any>(method: string, path: string, userId: string | null, body?: unknown) {
      const headers: Record<string, string> = {};
      if (userId) headers.authorization = `Bearer ${await tokenFor(userId)}`;
      if (body !== undefined) headers['content-type'] = 'application/json';
      const res = await app.request(
        path,
        { method, headers, body: body === undefined ? undefined : JSON.stringify(body) },
        testEnv,
      );
      const text = await res.text();
      return {
        status: res.status,
        headers: res.headers,
        body: (text ? JSON.parse(text) : null) as T,
      };
    },
    async postForm(path: string, userId: string, form: FormData) {
      const headers = { authorization: `Bearer ${await tokenFor(userId)}` };
      return app.request(path, { method: 'POST', headers, body: form }, testEnv);
    },
  };
}

export const countRows = async (table: string) =>
  (await env.DB.prepare(`SELECT count(*) AS n FROM ${table}`).first<{ n: number }>())?.n ?? 0;

/** Storage is shared within a test file; clear user data between tests. */
export async function resetData() {
  await env.DB.batch(
    [
      'assistant_contexts',
      'rate_limits',
      'receipts',
      'budgets',
      'savings_contributions',
      'savings_goals',
      'transactions',
      'transfers',
      'assistant_drafts',
      'ai_usage',
      'refresh_tokens',
      'devices',
      'wallets',
      'categories WHERE user_id IS NOT NULL',
      'users',
    ].map((t) => env.DB.prepare(`DELETE FROM ${t}`)),
  );
}
