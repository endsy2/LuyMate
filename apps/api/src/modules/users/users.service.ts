import { eq } from 'drizzle-orm';
import type { Db } from '../../db/client';
import {
  aiUsage,
  assistantContexts,
  assistantDrafts,
  budgets,
  categories,
  devices,
  rateLimits,
  receipts,
  refreshTokens,
  savingsContributions,
  savingsGoals,
  transactions,
  transfers,
  users,
  wallets,
} from '../../db/schema';
import { AppError } from '../../lib/errors';
import { deleteUserReceipts } from '../receipts/receipts.service';

const profileColumns = { id: users.id, displayName: users.displayName, locale: users.locale };

export async function getProfile(db: Db, userId: string) {
  const [row] = await db.select(profileColumns).from(users).where(eq(users.id, userId));
  if (!row) throw new AppError(404, 'USER_NOT_FOUND', 'User not found');
  return row;
}

/** displayName: null clears it. */
export async function updateProfile(
  db: Db,
  userId: string,
  patch: { displayName?: string | null; locale?: 'km' | 'en' },
) {
  const [row] = await db
    .update(users)
    .set(patch)
    .where(eq(users.id, userId))
    .returning(profileColumns);
  if (!row) throw new AppError(404, 'USER_NOT_FOUND', 'User not found');
  return row;
}

// ---------------------------------------------------------------------------
// Privacy: export and account deletion (LM-132)
// ---------------------------------------------------------------------------

/**
 * Everything stored about the caller, as JSON. Secrets and hashes (device-id hash, refresh-token
 * hashes, IP HMAC) are left out; receipt images are listed as metadata (download each via
 * GET /receipts/:id). Pending assistant drafts and clarification contexts expire within minutes
 * and are not included.
 */
export async function exportUserData(db: Db, userId: string, now: number) {
  const mine = <T extends { userId: unknown }>(table: T) =>
    eq(table.userId as typeof users.id, userId);
  const [user] = await db.select().from(users).where(eq(users.id, userId));
  if (!user) throw new AppError(404, 'USER_NOT_FOUND', 'User not found');
  const [
    walletRows,
    categoryRows,
    transactionRows,
    transferRows,
    budgetRows,
    goalRows,
    contributionRows,
    receiptRows,
    deviceRows,
    usageRows,
  ] = await Promise.all([
    db.select().from(wallets).where(mine(wallets)),
    db.select().from(categories).where(mine(categories)),
    db.select().from(transactions).where(mine(transactions)),
    db.select().from(transfers).where(mine(transfers)),
    db.select().from(budgets).where(mine(budgets)),
    db.select().from(savingsGoals).where(mine(savingsGoals)),
    db.select().from(savingsContributions).where(mine(savingsContributions)),
    db
      .select({
        id: receipts.id,
        mime: receipts.mime,
        sizeBytes: receipts.sizeBytes,
        draftId: receipts.draftId,
        consentAt: receipts.consentAt,
        retentionUntil: receipts.retentionUntil,
        createdAt: receipts.createdAt,
      })
      .from(receipts)
      .where(mine(receipts)),
    db
      .select({ id: devices.id, createdAt: devices.createdAt, lastSeenAt: devices.lastSeenAt })
      .from(devices)
      .where(mine(devices)),
    db
      .select({
        kind: aiUsage.kind,
        requestType: aiUsage.requestType,
        model: aiUsage.model,
        success: aiUsage.success,
        localDate: aiUsage.localDate,
        createdAt: aiUsage.createdAt,
      })
      .from(aiUsage)
      .where(mine(aiUsage)),
  ]);
  return {
    exportedAt: now,
    user,
    wallets: walletRows,
    categories: categoryRows,
    transactions: transactionRows,
    transfers: transferRows,
    budgets: budgetRows,
    savingsGoals: goalRows,
    savingsContributions: contributionRows,
    receipts: receiptRows,
    devices: deviceRows,
    aiUsage: usageRows,
  };
}

/**
 * Permanently deletes the caller's data. Receipt images go first (R2), then every row in one D1
 * batch (atomic: all or nothing), children before parents, then a final R2 sweep by key prefix. AI usage rows are anonymized instead
 * (user_id → "deleted") so app-wide daily quotas stay correct. Refresh tokens are deleted, and
 * `requireAuth` rejects the remaining access tokens because the user row is gone.
 * Safe to repeat: a second run finds nothing to delete.
 */
export async function deleteAccount(db: Db, bucket: R2Bucket, userId: string) {
  await deleteUserReceipts(db, bucket, userId);
  await db.batch([
    db.update(aiUsage).set({ userId: 'deleted' }).where(eq(aiUsage.userId, userId)),
    db.delete(rateLimits).where(eq(rateLimits.key, `u:${userId}`)),
    db.delete(refreshTokens).where(eq(refreshTokens.userId, userId)),
    db.delete(devices).where(eq(devices.userId, userId)),
    // Rows a concurrent upload added after the sweep above (their FK would fail the batch).
    db.delete(receipts).where(eq(receipts.userId, userId)),
    db.delete(assistantContexts).where(eq(assistantContexts.userId, userId)),
    db.delete(savingsContributions).where(eq(savingsContributions.userId, userId)),
    db.delete(savingsGoals).where(eq(savingsGoals.userId, userId)),
    db.delete(budgets).where(eq(budgets.userId, userId)),
    db.delete(transactions).where(eq(transactions.userId, userId)),
    db.delete(transfers).where(eq(transfers.userId, userId)),
    db.delete(assistantDrafts).where(eq(assistantDrafts.userId, userId)),
    db.delete(categories).where(eq(categories.userId, userId)),
    db.delete(wallets).where(eq(wallets.userId, userId)),
    db.delete(users).where(eq(users.id, userId)),
  ]);
  // Objects of those late rows: the rows are gone, so sweep by the user's key prefix.
  for (;;) {
    const listed = await bucket.list({ prefix: `receipts/${userId}/` });
    if (listed.objects.length) await bucket.delete(listed.objects.map((o) => o.key));
    if (!listed.truncated) return;
  }
}
