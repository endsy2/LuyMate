/**
 * LM-140: the vertical slice end to end, as the app does it, with the mock AI (no paid calls):
 * fresh device → voice upload → preview → confirm with spoken reply → daily total → nothing duplicated on retry.
 */
import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { MockProvider } from '../src/ai/providers/mock.provider';
import { pcmToWav } from '../src/lib/audio';
import { localDate } from '../src/lib/dates';
import { countRows, resetData } from './helpers';

const NOW = Date.now(); // real clock: access tokens are checked against it
const provider = new MockProvider();
const app = createApp({ provider: () => provider, now: () => NOW });

async function call(path: string, init: RequestInit & { token?: string } = {}) {
  const headers = new Headers(init.headers);
  if (init.token) headers.set('authorization', `Bearer ${init.token}`);
  const res = await app.request(path, { ...init, headers }, env);
  // eslint-disable-next-line @typescript-eslint/no-explicit-any -- shape checked by the assertions
  return { status: res.status, body: (await res.json()) as Record<string, any> };
}
const json = (body: unknown) => ({
  method: 'POST',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify(body),
});

beforeEach(resetData);

describe('vertical slice (LM-140)', () => {
  it('voice → preview → confirm → daily total updated → spoken Khmer confirmation', async () => {
    // 1. First launch: the app registers the device and gets default wallets.
    const reg = await call(
      '/api/v1/auth/register-device',
      json({ deviceId: crypto.randomUUID(), locale: 'km' }),
    );
    expect(reg.status).toBe(201);
    const token = reg.body.accessToken as string;
    const today = localDate(NOW);
    const before = await call('/api/v1/analytics/daily', { token });
    expect(before.body).toMatchObject({ date: today, expense: { KHR: 0, USD: 0 }, count: 0 });

    // 2. Voice upload (1 s of 16 kHz mono WAV, as the app records it).
    const form = new FormData();
    form.append(
      'audio',
      new File([pcmToWav(new Uint8Array(32_000), 16_000)], 'voice.wav', { type: 'audio/wav' }),
    );
    form.append('durationMs', '1000');
    form.append('locale', 'km');
    form.append('voiceReply', 'false');
    const voice = await call('/api/v1/assistant/voice', { method: 'POST', body: form, token });
    expect(voice.status).toBe(200);
    expect(voice.body.status).toBe('preview');
    expect(voice.body.transcript).toBe('ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ');
    const draft = voice.body.draft;
    expect(draft.transactions).toEqual([
      expect.objectContaining({
        type: 'expense',
        amountMinor: 12000,
        currency: 'KHR',
        categoryKey: 'food',
      }),
    ]);
    expect(await countRows('transactions')).toBe(0); // nothing saved before confirmation

    // 3. Confirm with a spoken reply.
    const confirm = await call('/api/v1/assistant/confirm', {
      ...json({ draftId: draft.id, locale: 'km', voiceReply: true }),
      token,
    });
    expect(confirm.status).toBe(200);
    expect(confirm.body.message.text).toBe('បានរក្សាទុក ១ ប្រតិបត្តិការ។ ចំណាយ ១២,០០០ ៛។');
    expect(confirm.body.audio).toMatchObject({ mimeType: 'audio/wav' });
    expect(atob(confirm.body.audio.base64).slice(0, 4)).toBe('RIFF');

    // 4. Daily total updated, per currency.
    const after = await call('/api/v1/analytics/daily', { token });
    expect(after.body).toMatchObject({ date: today, expense: { KHR: 12000, USD: 0 }, count: 1 });

    // 5. A retried confirm (lost response) replays without saving twice.
    const retry = await call('/api/v1/assistant/confirm', {
      ...json({ draftId: draft.id, locale: 'km' }),
      token,
    });
    expect(retry.body).toMatchObject({
      replayed: true,
      transactionIds: confirm.body.transactionIds,
    });
    expect(await countRows('transactions')).toBe(1);
  });
});
