import { eq } from 'drizzle-orm';
import { z } from 'zod';
import type { Db } from '../../db/client';
import { assistantContexts } from '../../db/schema';
import { CATEGORY_KEYS } from '../../db/system-categories';
import {
  detectCurrencies,
  findMoneySpan,
  isBareMoneyAnswer,
  parseMoneyText,
} from '../../lib/khmer-number';
import { CURRENCIES, type Currency } from '../../lib/money';
import type { ClarificationReason } from '../schemas/assistant-response.schema';
import type { ModelIntent } from '../schemas/intent.schema';
import { modelTransactionSchema } from '../schemas/transaction.schema';

/** Clarification follow-up (LM-053). */
export const CONTEXT_TTL_MS = 10 * 60 * 1000;
const RESOLVABLE: readonly ClarificationReason[] = ['MISSING_AMOUNT', 'MISSING_CURRENCY'];

/** Validated fields only: a decimal amount, a currency, a category and a relative/ISO date. No words. */
const pendingItemSchema = z.object({
  type: z.enum(['expense', 'income']),
  amount: z
    .string()
    .regex(/^\d+(\.\d+)?$/)
    .max(20)
    .nullable(),
  currency: z.enum(CURRENCIES).nullable(),
  categoryKey: z.enum(CATEGORY_KEYS).nullable(),
  dayOffset: modelTransactionSchema.shape.dayOffset,
  isoDate: modelTransactionSchema.shape.isoDate,
});
export const pendingContextSchema = z.object({
  intent: z.enum(['CREATE_EXPENSE', 'CREATE_INCOME']),
  items: z.array(pendingItemSchema).min(1).max(10),
});
export type PendingContext = z.infer<typeof pendingContextSchema>;

/**
 * The context worth keeping after a create request ended in clarification, or null when the
 * missing information is not something a short reply can supply (ambiguous amount, wallet, date…).
 */
export function pendingContext(
  intent: ModelIntent,
  reasons: ClarificationReason[],
  sourceText: string,
): PendingContext | null {
  if (intent.intent !== 'CREATE_EXPENSE' && intent.intent !== 'CREATE_INCOME') return null;
  if (reasons.length === 0 || !reasons.every((r) => RESOLVABLE.includes(r))) return null;
  const single = intent.transactions.length === 1;
  const evidenced = detectCurrencies(sourceText);
  const items = [];
  for (const t of intent.transactions) {
    // An unreadable span ("five dollars") supplies no amount, so it only needs a number from the user.
    const parsed = t.amountText ? parseMoneyText(t.amountText) : null;
    if (parsed && !findMoneySpan(sourceText, t.amountText!)) return null;
    if (parsed?.ambiguous) return null;
    const modelCurrencyOk =
      single && t.currency !== null && evidenced.length === 1 && evidenced[0] === t.currency;
    items.push({
      type: t.type,
      amount: parsed?.amount ?? null, // never the model's own amount
      currency: parsed?.currency ?? (modelCurrencyOk ? t.currency : null),
      categoryKey: t.categoryKey,
      dayOffset: t.dayOffset,
      isoDate: t.isoDate,
    });
  }
  const ctx = pendingContextSchema.safeParse({ intent: intent.intent, items });
  return ctx.success ? ctx.data : null;
}

export async function saveContext(db: Db, userId: string, ctx: PendingContext, now: number) {
  const row = { payload: JSON.stringify(ctx), expiresAt: now + CONTEXT_TTL_MS, createdAt: now };
  await db
    .insert(assistantContexts)
    .values({ userId, ...row })
    .onConflictDoUpdate({ target: assistantContexts.userId, set: row });
}

/** Removes the caller's context and returns it if still live. Every new request clears it. */
export async function takeContext(db: Db, userId: string, now: number) {
  const [row] = await db
    .delete(assistantContexts)
    .where(eq(assistantContexts.userId, userId))
    .returning();
  if (!row || row.expiresAt <= now) return null;
  const parsed = pendingContextSchema.safeParse(JSON.parse(row.payload));
  return parsed.success ? parsed.data : null;
}

const marker = (c: Currency | null) => (c === 'USD' ? '$' : c === 'KHR' ? 'រៀល' : '');

/**
 * Fills the missing currency/amount from a short reply. Returns a synthetic model intent whose
 * money spans are rebuilt from validated fields, plus the matching source text, so the result goes
 * through exactly the same normalization as a first request. Null when the reply does not answer.
 */
export function answerContext(
  ctx: PendingContext,
  reply: string,
): { intent: ModelIntent; sourceText: string } | null {
  if (!isBareMoneyAnswer(reply)) return null;
  const currencies = detectCurrencies(reply);
  const parsed = parseMoneyText(reply);
  if (currencies.length > 1 || parsed?.ambiguous) return null;
  const currency = parsed?.currency ?? currencies[0] ?? null;

  let changed = false;
  const missingAmount = ctx.items.filter((i) => i.amount === null).length;
  const items = ctx.items.map((i) => {
    const next = { ...i };
    if (next.amount === null && parsed && missingAmount === 1) {
      next.amount = parsed.amount;
      changed = true;
    }
    if (next.currency === null && currency) {
      next.currency = currency;
      changed = true;
    }
    return next;
  });
  if (!changed) return null;

  const spans = items.map((i) => {
    if (i.amount === null) return null;
    return i.currency === 'USD' ? `$${i.amount}` : `${i.amount} ${marker(i.currency)}`.trim();
  });
  return {
    sourceText: items.map((i, n) => spans[n] ?? marker(i.currency)).join(' , '),
    intent: {
      intent: ctx.intent,
      confidence: 1,
      language: 'mixed',
      transcript: null,
      transactions: items.map((i, n) => ({
        type: i.type,
        amountText: spans[n] ?? null,
        amount: null,
        currency: i.currency,
        categoryKey: i.categoryKey,
        description: null,
        dayOffset: i.dayOffset,
        isoDate: i.isoDate,
        walletHint: null,
      })),
      query: null,
      clarificationNeeded: false,
      injectionSuspected: false,
    },
  };
}
