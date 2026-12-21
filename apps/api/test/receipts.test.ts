import { env } from 'cloudflare:test';
import { beforeEach, describe, expect, it } from 'vitest';
import { createDb } from '../src/db/client';
import { purgeExpiredReceipts } from '../src/modules/receipts/receipts.service';
import { runScheduled } from '../src/scheduled';
import { countRows, makeClient, NOW, resetData, seedUser, tokenFor } from './helpers';

const client = makeClient();
const jpeg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, ...new Array(64).fill(7)]);
const DAY = 24 * 60 * 60 * 1000;

async function upload(store?: string, user = 'alice') {
  const f = new FormData();
  f.append('image', new File([jpeg], 'r.jpg', { type: 'image/jpeg' }));
  if (store !== undefined) f.append('store', store);
  const res = await client.postForm('/api/v1/assistant/receipt', user, f);
  return (await res.json()) as Record<string, unknown> & { receiptId?: string | null };
}
const objectCount = async () => (await env.RECEIPTS.list()).objects.length;
const getImage = async (id: string, user = 'alice') =>
  client.request(`/api/v1/receipts/${id}`, {
    headers: { authorization: `Bearer ${await tokenFor(user)}` },
  });

beforeEach(async () => {
  await resetData();
  const all = await env.RECEIPTS.list();
  if (all.objects.length) await env.RECEIPTS.delete(all.objects.map((o) => o.key));
  await seedUser('alice');
  await seedUser('bob');
});

describe('receipt storage with consent (LM-111)', () => {
  it('no image is stored without consent (default and store=false)', async () => {
    const a = await upload();
    const b = await upload('false');
    expect(a.status).toBe('preview');
    expect(a.receiptId).toBeUndefined();
    expect(b.receiptId).toBeUndefined();
    expect(await countRows('receipts')).toBe(0);
    expect(await objectCount()).toBe(0);
  });

  it('store=true keeps the image with consent time, retention and the draft link', async () => {
    const res = await upload('true');
    expect(res.status).toBe('preview');
    const row = await env.DB.prepare('SELECT * FROM receipts').first<Record<string, unknown>>();
    expect(row).toMatchObject({
      id: res.receiptId,
      user_id: 'alice',
      r2_key: `receipts/alice/${res.receiptId}`,
      mime: 'image/jpeg',
      size_bytes: jpeg.length,
      draft_id: (res.draft as { id: string }).id,
      consent_at: NOW,
      retention_until: NOW + 30 * DAY,
    });
    expect(await objectCount()).toBe(1);
  });

  it('only the owner can download it; others get 404', async () => {
    const { receiptId } = await upload('true');
    const mine = await getImage(receiptId!);
    expect(mine.status).toBe(200);
    expect(mine.headers.get('content-type')).toBe('image/jpeg');
    expect(mine.headers.get('cache-control')).toBe('private, no-store');
    expect(new Uint8Array(await mine.arrayBuffer())).toEqual(jpeg);
    expect((await getImage(receiptId!, 'bob')).status).toBe(404);
    expect((await client.request(`/api/v1/receipts/${receiptId}`)).status).toBe(401);
  });

  it('signed links open only that receipt, without a bearer token', async () => {
    const { receiptId } = await upload('true');
    const { receiptId: bobs } = await upload('true', 'bob');
    expect((await client.call('POST', `/api/v1/receipts/${bobs}/link`, 'alice')).status).toBe(404);
    const res = await client.call('POST', `/api/v1/receipts/${receiptId}/link`, 'alice');
    expect(res.status).toBe(200);
    const { url } = res.body as { url: string };
    const file = await client.request(url);
    expect(file.status).toBe(200);
    expect(new Uint8Array(await file.arrayBuffer())).toEqual(jpeg);
    const token = new URL(url, 'http://x').searchParams.get('token')!;
    // The token is bound to one receipt and is not an access token.
    expect((await client.request(`/api/v1/receipt-files/${bobs}?token=${token}`)).status).toBe(401);
    expect(
      (
        await client.request(`/api/v1/receipts/${receiptId}`, {
          headers: { authorization: `Bearer ${token}` },
        })
      ).status,
    ).toBe(401);
    // An access token is not a signed link.
    const access = await tokenFor('alice');
    expect(
      (await client.request(`/api/v1/receipt-files/${receiptId}?token=${access}`)).status,
    ).toBe(401);
    expect((await client.request(`/api/v1/receipt-files/${receiptId}?token=x.y.z`)).status).toBe(
      401,
    );
    // Deleted receipts stop opening.
    await client.call('DELETE', `/api/v1/receipts/${receiptId}`, 'alice');
    expect((await client.request(url)).status).toBe(404);
  });

  it('deletion removes the R2 object; another user cannot delete it', async () => {
    const { receiptId } = await upload('true');
    expect((await client.call('DELETE', `/api/v1/receipts/${receiptId}`, 'bob')).status).toBe(404);
    expect(await objectCount()).toBe(1);
    expect((await client.call('DELETE', `/api/v1/receipts/${receiptId}`, 'alice')).status).toBe(
      204,
    );
    expect(await objectCount()).toBe(0);
    expect(await countRows('receipts')).toBe(0);
    expect((await getImage(receiptId!)).status).toBe(404);
  });

  it('retention purge removes expired receipts (row + object) and keeps the rest', async () => {
    const old = await upload('true');
    await env.DB.prepare('UPDATE receipts SET retention_until = ? WHERE id = ?')
      .bind(NOW - 1, old.receiptId)
      .run();
    await upload('true');
    expect(await purgeExpiredReceipts(createDb(env.DB), env.RECEIPTS, NOW)).toBe(1);
    expect(await countRows('receipts')).toBe(1);
    expect(await objectCount()).toBe(1);
    // The cron entry point runs the same purge.
    expect(await runScheduled({ ...env }, NOW + 91 * DAY)).toMatchObject({ receipts: 1 });
    expect(await objectCount()).toBe(0);
  });
});
