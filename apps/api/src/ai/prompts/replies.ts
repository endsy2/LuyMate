import { SYSTEM_CATEGORIES, type CategoryKey } from '../../db/system-categories';
import type { Period } from '../../lib/dates';
import { arabicToKhmerDigits } from '../../lib/khmer-number';
import { formatMoney, type Currency } from '../../lib/money';
import type { ClarificationReason } from '../schemas/assistant-response.schema';
import type { DraftTransaction, DraftTransfer } from '../schemas/transaction.schema';

/**
 * User-facing replies are deterministic templates filled with backend-computed values.
 * The model never writes the numbers the user sees.
 */
export type Locale = 'km' | 'en';

const money = (minor: number, currency: Currency, locale: Locale) =>
  locale === 'km'
    ? arabicToKhmerDigits(formatMoney(minor, currency))
    : formatMoney(minor, currency);

const categoryName = (key: string, locale: Locale) => {
  const c = SYSTEM_CATEGORIES.find((x) => x.key === (key as CategoryKey));
  return c ? (locale === 'km' ? c.nameKm : c.nameEn) : key;
};

const PERIOD_NAMES: Record<Period, Record<Locale, string>> = {
  today: { km: 'ថ្ងៃនេះ', en: 'today' },
  yesterday: { km: 'ម្សិលមិញ', en: 'yesterday' },
  this_week: { km: 'សប្តាហ៍នេះ', en: 'this week' },
  this_month: { km: 'ខែនេះ', en: 'this month' },
  last_month: { km: 'ខែមុន', en: 'last month' },
};
export const periodName = (p: Period, locale: Locale) => PERIOD_NAMES[p][locale];

/** "12,000 ៛ and $2.00" — each currency listed separately, never summed together. */
export function totalsText(totals: Record<Currency, number>, locale: Locale): string {
  const parts = (['KHR', 'USD'] as const)
    .filter((c) => totals[c] > 0)
    .map((c) => money(totals[c], c, locale));
  if (parts.length === 0) return money(0, 'KHR', locale);
  return parts.join(locale === 'km' ? ' និង ' : ' and ');
}

const dayText = (date: string, today: string, locale: Locale) =>
  date === today ? periodName('today', locale) : locale === 'km' ? arabicToKhmerDigits(date) : date;

const PREVIEW_HEAD: Record<Locale, string> = {
  km: 'សូមពិនិត្យ និងបញ្ជាក់៖',
  en: 'Please review and confirm:',
};

/** "• ផ្ទេរ $៥០.០០ ពី ABA ទៅ Cash USD ថ្ងៃនេះ" */
export function transferPreviewText(t: DraftTransfer, locale: Locale, today: string): string {
  const amount = money(t.amountMinor, t.currency, locale);
  const when = dayText(t.localDate, today, locale);
  const line =
    locale === 'km'
      ? `• ផ្ទេរ ${amount} ពី ${t.fromWalletName} ទៅ ${t.toWalletName} ${when}`
      : `• Transfer ${amount} from ${t.fromWalletName} to ${t.toWalletName} ${when}`;
  return `${PREVIEW_HEAD[locale]}\n${line}`;
}

type ItemFields = Pick<
  DraftTransaction,
  'type' | 'amountMinor' | 'currency' | 'categoryKey' | 'localDate'
>;

/** "ចំណាយ ១២,០០០ ៛ (អាហារ) ថ្ងៃនេះ" */
function itemText(t: ItemFields, locale: Locale, today: string): string {
  const kind = {
    expense: { km: 'ចំណាយ', en: 'Expense' },
    income: { km: 'ចំណូល', en: 'Income' },
  }[t.type][locale];
  return `${kind} ${money(t.amountMinor, t.currency, locale)} (${categoryName(t.categoryKey, locale)}) ${dayText(t.localDate, today, locale)}`;
}

export function previewText(items: ItemFields[], locale: Locale, today: string): string {
  return [PREVIEW_HEAD[locale], ...items.map((t) => `• ${itemText(t, locale, today)}`)].join('\n');
}

/** Preview of deleting / changing the user's latest transaction (LM-054). */
export function deletePreviewText(target: ItemFields, locale: Locale, today: string): string {
  const head = locale === 'km' ? 'តើលុបប្រតិបត្តិការនេះមែនទេ?' : 'Delete this transaction?';
  return `${head}\n• ${itemText(target, locale, today)}`;
}

export function updatePreviewText(
  before: ItemFields,
  after: ItemFields,
  locale: Locale,
  today: string,
): string {
  const km = locale === 'km';
  return [
    km ? 'តើកែប្រែប្រតិបត្តិការនេះមែនទេ?' : 'Update this transaction?',
    `• ${km ? 'មុន' : 'Before'}: ${itemText(before, locale, today)}`,
    `• ${km ? 'ក្រោយ' : 'After'}: ${itemText(after, locale, today)}`,
  ].join('\n');
}

export const noTransactionsText = (locale: Locale) =>
  locale === 'km' ? 'អ្នកមិនទាន់មានប្រតិបត្តិការទេ។' : "You don't have any transactions yet.";

const CLARIFY: Record<ClarificationReason, Record<Locale, string>> = {
  AMBIGUOUS_INTENT: {
    km: 'សុំទោស ខ្ញុំមិនយល់ទេ។ អ្នកអាចប្រាប់ពីចំណាយ ចំណូល ឬសួរពីសមតុល្យ។',
    en: "Sorry, I didn't understand. You can tell me an expense or income, or ask about your balance.",
  },
  MISSING_AMOUNT: { km: 'តើចំនួនទឹកប្រាក់ប៉ុន្មាន?', en: 'How much was it?' },
  AMBIGUOUS_AMOUNT: {
    km: 'ខ្ញុំមិនច្បាស់ពីចំនួនទឹកប្រាក់ទេ។ សូមប្រាប់ម្តងទៀត។',
    en: "I'm not sure about the amount. Please say it again.",
  },
  MISSING_CURRENCY: { km: 'តើជាប្រាក់រៀល ឬដុល្លារ?', en: 'Is that in riel or US dollars?' },
  MISSING_WALLET: { km: 'តើប្រើកាបូបណា?', en: 'Which wallet should I use?' },
  INVALID_DATE: { km: 'តើថ្ងៃណា?', en: 'Which day was it?' },
  NO_TRANSACTIONS: { km: 'ខ្ញុំរកមិនឃើញប្រតិបត្តិការទេ។', en: "I couldn't find a transaction in that." },
  CURRENCY_MISMATCH: {
    km: 'កាបូបទាំងពីរត្រូវតែប្រើរូបិយប័ណ្ណដូចគ្នា។ ខ្ញុំមិនប្តូររៀល និងដុល្លារទេ។',
    en: "Both sides must use the same currency. I don't convert between riel and dollars.",
  },
};
export const clarificationText = (reasons: ClarificationReason[], locale: Locale) =>
  reasons
    .map((r) => CLARIFY[r][locale])
    .filter((v, i, a) => a.indexOf(v) === i)
    .join(' ');

export const helpText = (locale: Locale) =>
  locale === 'km'
    ? 'អ្នកអាចនិយាយ ឬសរសេរ ឧ. «ថ្ងៃនេះចាយ ១២០០០ រៀល ទិញបាយ» ឬសួរ «ខែនេះចាយអស់ប៉ុន្មាន?»'
    : 'Say or type things like "I spent $2 on coffee" or ask "How much did I spend this month?"';

export const unsupportedText = (locale: Locale) =>
  locale === 'km' ? 'មុខងារនេះមិនទាន់មាននៅឡើយទេ។' : "That feature isn't available yet.";

export function expenseSummaryText(
  period: Period,
  totals: Record<Currency, number>,
  locale: Locale,
  income = false,
) {
  const p = periodName(period, locale);
  if (locale === 'km') return `${p} អ្នក${income ? 'ទទួលបាន' : 'ចាយ'} ${totalsText(totals, locale)}។`;
  return `You ${income ? 'received' : 'spent'} ${totalsText(totals, locale)} ${p}.`;
}

export function comparisonText(
  a: { period: Period; totals: Record<Currency, number> },
  b: { period: Period; totals: Record<Currency, number> },
  locale: Locale,
) {
  return `${periodName(a.period, locale)}: ${totalsText(a.totals, locale)}; ${periodName(b.period, locale)}: ${totalsText(b.totals, locale)}`;
}

export function balanceText(
  wallets: Array<{ name: string; currency: Currency; balanceMinor: number }>,
  locale: Locale,
) {
  if (wallets.length === 0)
    return locale === 'km' ? 'អ្នកមិនទាន់មានកាបូបទេ។' : "You don't have any wallets yet.";
  const head = locale === 'km' ? 'សមតុល្យ៖' : 'Balances:';
  return [
    head,
    ...wallets.map((w) => `• ${w.name}: ${money(w.balanceMinor, w.currency, locale)}`),
  ].join('\n');
}

export function historyText(count: number, period: Period, locale: Locale) {
  const n = locale === 'km' ? arabicToKhmerDigits(String(count)) : String(count);
  return locale === 'km'
    ? `${periodName(period, locale)} មាន ${n} ប្រតិបត្តិការ។`
    : `${n} transactions ${periodName(period, locale)}.`;
}

export const confirmedText = (count: number, locale: Locale) =>
  locale === 'km'
    ? `បានរក្សាទុក ${arabicToKhmerDigits(String(count))} ប្រតិបត្តិការ។`
    : `Saved ${count} transaction${count === 1 ? '' : 's'}.`;

/** "បានរក្សាទុក ២ ប្រតិបត្តិការ។ ចំណាយ ៨,០០០ ៛ និង $២.០០។" — amounts come from the saved rows. */
export function savedText(
  count: number,
  totals: { expense: Record<Currency, number>; income: Record<Currency, number> },
  locale: Locale,
) {
  const has = (t: Record<Currency, number>) => t.KHR > 0 || t.USD > 0;
  const parts = [confirmedText(count, locale)];
  if (has(totals.expense))
    parts.push(
      locale === 'km'
        ? `ចំណាយ ${totalsText(totals.expense, locale)}។`
        : `Expense: ${totalsText(totals.expense, locale)}.`,
    );
  if (has(totals.income))
    parts.push(
      locale === 'km'
        ? `ចំណូល ${totalsText(totals.income, locale)}។`
        : `Income: ${totalsText(totals.income, locale)}.`,
    );
  return parts.join(' ');
}

/** Budget status lines; amounts come from SQL, each budget in its own currency. */
export function budgetStatusText(
  budgets: Array<{
    nameKm: string;
    nameEn: string;
    currency: Currency;
    limitMinor: number;
    spentMinor: number;
    remainingMinor: number;
  }>,
  categoryKey: string | null,
  locale: Locale,
) {
  if (budgets.length === 0) {
    if (categoryKey) {
      const name = categoryName(categoryKey, locale);
      return locale === 'km'
        ? `អ្នកមិនទាន់មានថវិកាសម្រាប់ ${name} ខែនេះទេ។ អ្នកអាចកំណត់វានៅក្នុងទំព័រថវិកា។`
        : `You don't have a ${name} budget for this month yet. You can set one in Budgets.`;
    }
    return locale === 'km'
      ? 'អ្នកមិនទាន់បានកំណត់ថវិកាសម្រាប់ខែនេះទេ។ អ្នកអាចកំណត់វានៅក្នុងទំព័រថវិកា។'
      : "You haven't set any budgets for this month yet. You can set one in Budgets.";
  }
  const lines = budgets.map((b) => {
    const name = locale === 'km' ? b.nameKm : b.nameEn;
    const spent = money(b.spentMinor, b.currency, locale);
    const limit = money(b.limitMinor, b.currency, locale);
    const left = money(Math.abs(b.remainingMinor), b.currency, locale);
    const over = b.remainingMinor < 0;
    return locale === 'km'
      ? `• ${name}: ចាយ ${spent} នៃ ${limit} (${over ? 'លើស' : 'នៅសល់'} ${left})`
      : `• ${name}: spent ${spent} of ${limit} (${left} ${over ? 'over' : 'left'})`;
  });
  return [locale === 'km' ? 'ថវិកាខែនេះ៖' : 'Budgets this month:', ...lines].join('\n');
}

/** Message after POST /assistant/confirm, built from the confirmed draft (amounts from the backend). */
export function confirmationText(
  summary:
    | {
        kind: 'transactions';
        totals: { expense: Record<Currency, number>; income: Record<Currency, number> };
      }
    | { kind: 'transfer' | 'update' | 'delete'; amountMinor: number; currency: Currency },
  count: number,
  locale: Locale,
): string {
  if (summary.kind === 'transactions') return savedText(count, summary.totals, locale);
  const amount = money(summary.amountMinor, summary.currency, locale);
  const km = locale === 'km';
  switch (summary.kind) {
    case 'transfer':
      return km ? `បានផ្ទេរ ${amount} រួចរាល់។` : `Transferred ${amount}.`;
    case 'update':
      return km
        ? `បានកែប្រែប្រតិបត្តិការ។ ចំនួនថ្មី ${amount}។`
        : `Transaction updated. New amount: ${amount}.`;
    case 'delete':
      return km ? `បានលុបប្រតិបត្តិការ ${amount}។` : `Deleted the ${amount} transaction.`;
  }
}
