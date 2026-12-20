import { SYSTEM_CATEGORIES } from '../../db/system-categories';
import { addDays, isIsoDate } from '../../lib/dates';
import { AppError } from '../../lib/errors';
import { detectCurrencies, findMoneySpan, parseMoneyText } from '../../lib/khmer-number';
import { MAX_TRANSACTION_MINOR, MoneyError, toMinorUnits, type Currency } from '../../lib/money';
import type { AiConfig } from '../config/ai.config';
import {
  AiProviderError,
  type AiProvider,
  type MediaInput,
  type Usage,
} from '../providers/ai-provider';
import { buildUserPrompt, SYSTEM_PROMPT } from '../prompts/system.prompt';
import type { ClarificationReason } from '../schemas/assistant-response.schema';
import {
  modelIntentJsonSchema,
  modelIntentSchema,
  type ModelIntent,
} from '../schemas/intent.schema';
import type {
  DraftTransaction,
  DraftTransfer,
  ModelTransaction,
} from '../schemas/transaction.schema';

export const MIN_INTENT_CONFIDENCE = 0.6;

/** Retries transient provider errors (429/5xx/timeout) with exponential backoff, bounded. */
export async function withRetry<T>(
  fn: () => Promise<T>,
  maxRetries: number,
  baseMs: number,
): Promise<T> {
  for (let attempt = 0; ; attempt++) {
    try {
      return await fn();
    } catch (err) {
      if (!(err instanceof AiProviderError) || !err.transient || attempt >= maxRetries) throw err;
      if (baseMs > 0) await new Promise((r) => setTimeout(r, baseMs * 2 ** attempt));
    }
  }
}

export interface UnderstandOutcome {
  intent: ModelIntent;
  usage: Usage;
}

/** Ask the provider for structured output and validate it. Throws AppError on invalid output. */
export async function understand(
  provider: AiProvider,
  ai: AiConfig,
  input: { kind: 'text' | 'voice' | 'receipt'; text?: string; media?: MediaInput; today: string },
): Promise<UnderstandOutcome> {
  const result = await withRetry(
    () =>
      provider.understand({
        model: ai.model,
        systemPrompt: SYSTEM_PROMPT,
        userPrompt: buildUserPrompt(input),
        media: input.media,
        responseJsonSchema: modelIntentJsonSchema,
        maxOutputTokens: ai.maxOutputTokens,
      }),
    ai.maxRetries,
    ai.retryBaseMs,
  );
  let json: unknown;
  try {
    json = JSON.parse(result.rawText);
  } catch {
    throw new AppError(502, 'AI_INVALID_OUTPUT', 'The assistant returned an unreadable response');
  }
  const parsed = modelIntentSchema.safeParse(json);
  if (!parsed.success)
    throw new AppError(502, 'AI_INVALID_OUTPUT', 'The assistant returned an invalid response');
  return { intent: parsed.data, usage: result.usage };
}

export interface WalletRef {
  id: string;
  name: string;
  currency: Currency;
}

export interface NormalizedTransactions {
  transactions: DraftTransaction[];
  reasons: ClarificationReason[];
}

/**
 * Turn untrusted model transactions into drafts using only backend logic:
 * amounts re-parsed from the user's words, currency never guessed, dates resolved
 * in Asia/Phnom_Penh, wallets resolved against the authenticated user's wallets.
 */
export function normalizeTransactions(
  intent: ModelIntent,
  ctx: { today: string; sourceText: string; wallets: WalletRef[]; receipt?: boolean },
): NormalizedTransactions {
  const reasons = new Set<ClarificationReason>();
  const transactions: DraftTransaction[] = [];
  if (intent.transactions.length === 0) reasons.add('NO_TRANSACTIONS');

  const single = intent.transactions.length === 1;
  for (const t of intent.transactions) {
    const result = normalizeOne(t, { ...ctx, single });
    if ('reason' in result) reasons.add(result.reason);
    else transactions.push(result.draft);
  }
  // The model's own "I need more information" flag applies when we found nothing more specific.
  if (reasons.size === 0 && intent.clarificationNeeded) reasons.add('AMBIGUOUS_INTENT');
  return { transactions: reasons.size > 0 ? [] : transactions, reasons: [...reasons] };
}

function normalizeOne(
  t: ModelTransaction,
  ctx: {
    today: string;
    sourceText: string;
    wallets: WalletRef[];
    single: boolean;
    receipt?: boolean;
  },
): { draft: DraftTransaction } | { reason: ClarificationReason } {
  const parsed = t.amountText ? parseMoneyText(t.amountText) : null;
  // Text/voice: an amount not re-derived from the user's words is never guessed (ask instead).
  // Only receipts may fall back to the model's amount (amountSource "model", KI-10).
  if (!parsed && !(ctx.receipt && t.amount)) return { reason: 'MISSING_AMOUNT' };
  // The "verbatim" span must really occur in the user's words, otherwise it is model-made.
  // Receipts have no user words (sourceText is empty); the confirmation step covers them.
  // It must also cover whole numbers: "5000" quoted out of "15000" is a wrong amount.
  const checkSpan = parsed !== null && (ctx.sourceText !== '' || !ctx.receipt);
  const found = checkSpan ? findMoneySpan(ctx.sourceText, t.amountText!) : null;
  if (checkSpan && !found) return { reason: 'AMBIGUOUS_AMOUNT' };
  if (parsed?.ambiguous) return { reason: 'AMBIGUOUS_AMOUNT' };
  // The model's own reading only cross-checks the user's words. Compared before the currency is
  // settled, so a contradiction is never hidden behind "which currency?" and then forgotten.
  if (parsed && t.amount && !sameDecimal(parsed.amount, t.amount))
    return { reason: 'AMBIGUOUS_AMOUNT' };

  // Currency: from the item's own words. Sentence-level evidence only counts for a single item,
  // otherwise "coffee 2 dollars, lunch 8000" could turn 8000 into dollars.
  let currency = parsed?.currency ?? null;
  if (!currency && t.currency && ctx.single) {
    const evidenced = detectCurrencies(ctx.sourceText);
    if (evidenced.length === 1 && evidenced[0] === t.currency) {
      // "3 cakes, 5000 riel": the riel belongs to 5000, so "3" must not become 3 riel.
      if (found && found.adjacent !== t.currency && found.numbers > 1)
        return { reason: 'AMBIGUOUS_AMOUNT' };
      currency = t.currency;
    }
  }
  if (!currency) return { reason: 'MISSING_CURRENCY' };

  let amountMinor: number;
  try {
    amountMinor = toMinorUnits((parsed?.amount ?? t.amount)!, currency);
  } catch (err) {
    if (err instanceof MoneyError) return { reason: 'AMBIGUOUS_AMOUNT' };
    throw err;
  }
  if (amountMinor <= 0 || amountMinor > MAX_TRANSACTION_MINOR[currency])
    return { reason: 'AMBIGUOUS_AMOUNT' };

  let localDate = ctx.today;
  if (t.isoDate) {
    if (!isIsoDate(t.isoDate) || t.isoDate > ctx.today || t.isoDate < addDays(ctx.today, -366)) {
      return { reason: 'INVALID_DATE' };
    }
    localDate = t.isoDate;
  } else if (t.dayOffset !== null) {
    localDate = addDays(ctx.today, t.dayOffset);
  }

  const candidates = ctx.wallets.filter((w) => w.currency === currency);
  const hinted = t.walletHint
    ? candidates.filter((w) => w.name.toLowerCase().includes(t.walletHint!.toLowerCase()))
    : [];
  const wallet =
    hinted.length === 1 ? hinted[0] : candidates.length === 1 ? candidates[0] : undefined;
  if (!wallet) return { reason: 'MISSING_WALLET' };

  const fallbackCategory = t.type === 'income' ? 'other_income' : 'other_expense';
  const categoryOk =
    t.categoryKey !== null &&
    SYSTEM_CATEGORIES.some((c) => c.key === t.categoryKey && c.kind === t.type);
  return {
    draft: {
      type: t.type,
      amountMinor,
      currency,
      categoryKey: categoryOk ? t.categoryKey! : fallbackCategory,
      walletId: wallet.id,
      localDate,
      note: t.description,
      amountSource: parsed ? 'text' : 'model',
    },
  };
}

/**
 * CREATE_TRANSFER: amount/currency/date come from transactions[0] through the same checks as an
 * expense (source wallet = fromWalletHint). The destination must be another active wallet of the
 * same currency; a named wallet in another currency → CURRENCY_MISMATCH (no conversion).
 */
export function normalizeTransfer(
  intent: ModelIntent,
  ctx: { today: string; sourceText: string; wallets: WalletRef[] },
): { transfer: DraftTransfer } | { reasons: ClarificationReason[] } {
  const t = intent.transactions[0];
  if (!t || intent.transactions.length > 1) return { reasons: ['MISSING_AMOUNT'] };
  const hints = intent.transfer ?? { fromWalletHint: null, toWalletHint: null };
  const matches = (w: WalletRef, hint: string | null) =>
    hint !== null && w.name.toLowerCase().includes(hint.toLowerCase());
  const from = normalizeOne(
    { ...t, type: 'expense', categoryKey: null, walletHint: hints.fromWalletHint },
    { ...ctx, single: true },
  );
  if ('reason' in from) return { reasons: [from.reason] };
  const { walletId, amountMinor, currency, localDate, note } = from.draft;
  const others = ctx.wallets.filter((w) => w.id !== walletId);
  const sameCurrency = others.filter((w) => w.currency === currency);
  const hinted = sameCurrency.filter((w) => matches(w, hints.toWalletHint));
  const to =
    hinted.length === 1
      ? hinted[0]
      : !hints.toWalletHint && sameCurrency.length === 1
        ? sameCurrency[0]
        : undefined;
  if (!to) {
    const otherCurrency = others.some(
      (w) => w.currency !== currency && matches(w, hints.toWalletHint),
    );
    return {
      reasons: [otherCurrency && hinted.length === 0 ? 'CURRENCY_MISMATCH' : 'MISSING_WALLET'],
    };
  }
  const fromWallet = ctx.wallets.find((w) => w.id === walletId)!;
  return {
    transfer: {
      fromWalletId: walletId,
      toWalletId: to.id,
      fromWalletName: fromWallet.name,
      toWalletName: to.name,
      amountMinor,
      currency,
      localDate,
      note,
    },
  };
}

/**
 * UPDATE_TRANSACTION of the latest transaction: the new amount is re-derived from the user's words
 * like any expense, in the target's own wallet (its currency cannot change: a different stated
 * currency → CURRENCY_MISMATCH, none → MISSING_CURRENCY). Category and date change only when the
 * model names a valid one; the note is never changed.
 */
export function normalizeUpdate(
  intent: ModelIntent,
  target: Omit<DraftTransaction, 'amountSource'> & { id: string },
  ctx: { today: string; sourceText: string },
): { transaction: DraftTransaction } | { reasons: ClarificationReason[] } {
  const t = intent.transactions[0];
  if (!t || intent.transactions.length > 1) return { reasons: ['MISSING_AMOUNT'] };
  const stated = t.amountText ? parseMoneyText(t.amountText)?.currency : null;
  if (stated && stated !== target.currency) return { reasons: ['CURRENCY_MISMATCH'] };
  const result = normalizeOne(
    { ...t, type: target.type, walletHint: null },
    {
      ...ctx,
      single: true,
      wallets: [{ id: target.walletId, name: '', currency: target.currency }],
    },
  );
  if ('reason' in result) return { reasons: [result.reason] };
  const categoryOk =
    t.categoryKey !== null &&
    SYSTEM_CATEGORIES.some((c) => c.key === t.categoryKey && c.kind === target.type);
  const dated = t.dayOffset !== null || t.isoDate !== null;
  return {
    transaction: {
      ...result.draft,
      categoryKey: categoryOk ? result.draft.categoryKey : target.categoryKey,
      localDate: dated ? result.draft.localDate : target.localDate,
      note: null,
    },
  };
}

/** "2.50" equals "2.5"; compared as text, never as floating point. */
function sameDecimal(a: string, b: string): boolean {
  const canonical = (d: string) => {
    const [whole = '', frac = ''] = d.split('.');
    return `${whole.replace(/^0+(?=\d)/, '')}.${frac.replace(/0+$/, '')}`;
  };
  return canonical(a) === canonical(b);
}
