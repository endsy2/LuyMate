import { beforeEach, describe, expect, it } from 'vitest';
import { MockProvider } from '../src/ai/providers/mock.provider';
import { minDurationMs } from '../src/lib/audio';
import { makeClient, NOW, resetData, seedUser, tokenFor } from './helpers';

beforeEach(async () => {
  await resetData();
  await seedUser('alice');
  await seedUser('bob');
});

describe('burst rate limiting (LM-131)', () => {
  const limited = (now = NOW) =>
    makeClient(new MockProvider(), { RATE_LIMIT_PER_MINUTE: '60' }, now);

  it('61st request in a minute → 429 RATE_LIMITED; other users unaffected; next minute resets', async () => {
    const client = limited();
    for (let i = 0; i < 60; i++) {
      expect((await client.call('GET', '/api/v1/users/me', 'alice')).status).toBe(200);
    }
    const over = await client.call('GET', '/api/v1/users/me', 'alice');
    expect(over.status).toBe(429);
    expect(over.body.error.code).toBe('RATE_LIMITED');
    expect(Number(over.headers.get('retry-after'))).toBeGreaterThan(0);
    expect((await client.call('GET', '/api/v1/wallets', 'alice')).status).toBe(429);
    expect((await client.call('GET', '/api/v1/users/me', 'bob')).status).toBe(200);
    const nextMinute = limited(NOW + 60_000);
    expect((await nextMinute.call('GET', '/api/v1/users/me', 'alice')).status).toBe(200);
  });

  it('unauthenticated requests are limited per IP; /health is not limited', async () => {
    const client = limited();
    const from = (ip: string) =>
      client.request('/api/v1/users/me', { headers: { 'cf-connecting-ip': ip } });
    for (let i = 0; i < 60; i++) expect((await from('203.0.113.9')).status).toBe(401);
    expect((await from('203.0.113.9')).status).toBe(429);
    expect((await from('203.0.113.10')).status).toBe(401);
    for (let i = 0; i < 3; i++) expect((await client.request('/health')).status).toBe(200);
  });
});

describe('compressed audio duration check (LM-131)', () => {
  const aac = (bytes: number) => {
    const audio = new Uint8Array(bytes);
    audio.set([0xff, 0xf1, 0x50, 0x80]); // ADTS header
    return audio;
  };
  async function sendVoice(bytes: Uint8Array, durationMs: number) {
    const form = new FormData();
    form.append('audio', new File([bytes], 'v.aac', { type: 'audio/aac' }));
    form.append('durationMs', String(durationMs));
    return makeClient().postForm('/api/v1/assistant/voice', 'alice', form);
  }

  it('a 3.9 MB AAC claiming 1 s is rejected as too long', async () => {
    const res = await sendVoice(aac(3_900_000), 1_000);
    expect(res.status).toBe(413);
    expect(((await res.json()) as { error: { code: string } }).error.code).toBe('AUDIO_TOO_LONG');
  });

  it('a normal-sized recording with its real duration is accepted', async () => {
    // 10 s of 64 kbps AAC = 80 KB.
    expect((await sendVoice(aac(80_000), 10_000)).status).toBe(200);
  });

  it('lower bound uses the format ceiling', () => {
    expect(minDurationMs(4_000_000, 'audio/aac')).toBe(100_000);
    expect(minDurationMs(80_000, 'audio/aac')).toBe(2_000);
  });
});

describe('CORS (LM-131)', () => {
  const ORIGIN = 'http://localhost:5173';
  const preflight = (client: ReturnType<typeof makeClient>, origin: string) =>
    client.request('/api/v1/users/me', {
      method: 'OPTIONS',
      headers: {
        origin,
        'access-control-request-method': 'GET',
        'access-control-request-headers': 'authorization',
      },
    });

  it('no CORS headers unless configured', async () => {
    const client = makeClient();
    const res = await client.request('/health', { headers: { origin: ORIGIN } });
    expect(res.headers.get('access-control-allow-origin')).toBeNull();
    const pre = await preflight(client, ORIGIN);
    expect(pre.headers.get('access-control-allow-origin')).toBeNull();
    expect(pre.headers.get('access-control-allow-methods')).toBeNull();
  });

  it('allow-listed origins only, when CORS_ALLOWED_ORIGINS is set', async () => {
    const client = makeClient(new MockProvider(), {
      CORS_ALLOWED_ORIGINS: `${ORIGIN}, https://app.example`,
    });
    const ok = await client.request('/api/v1/users/me', {
      headers: { origin: ORIGIN, authorization: `Bearer ${await tokenFor('alice')}` },
    });
    expect(ok.status).toBe(200);
    expect(ok.headers.get('access-control-allow-origin')).toBe(ORIGIN);
    const pre = await preflight(client, ORIGIN);
    expect(pre.status).toBe(204);
    expect(pre.headers.get('access-control-allow-methods')).toContain('PATCH');
    const other = await client.request('/health', { headers: { origin: 'https://evil.example' } });
    expect(other.headers.get('access-control-allow-origin')).toBeNull();
  });
});
