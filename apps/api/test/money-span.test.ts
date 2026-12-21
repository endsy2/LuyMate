import { describe, expect, it } from 'vitest';
import type { ModelIntent } from '../src/ai/schemas/intent.schema';
import { pendingContext } from '../src/ai/services/follow-up.service';
import { normalizeTransactions } from '../src/ai/services/intent.service';
import {
  arabicToKhmerDigits,
  findMoneySpan,
  numberToKhmerWords,
  parseMoneyText,
} from '../src/lib/khmer-number';
import type { Currency } from '../src/lib/money';

/** LM-130: whatever span the model quotes, the app shows the user's real amount or asks. */
const wallets = [
  { id: 'k', name: 'Cash', currency: 'KHR' as const },
  { id: 'u', name: 'ABA', currency: 'USD' as const },
];
const intentFor = (amountText: string | null, currency: Currency | null): ModelIntent => ({
  intent: 'CREATE_EXPENSE',
  confidence: 1,
  language: 'mixed',
  transcript: null,
  transactions: [
    {
      type: 'expense',
      amountText,
      amount: null, // no cross-check available: the hardest case
      currency,
      categoryKey: 'food',
      description: null,
      dayOffset: 0,
      isoDate: null,
      walletHint: null,
    },
  ],
  query: null,
  clarificationNeeded: false,
  injectionSuspected: false,
});

/** "5000 KHR" when a preview would be shown, otherwise the reasons for asking. */
const preview = (source: string, span: string, currency: Currency | null = null) => {
  const r = normalizeTransactions(intentFor(span, currency), {
    today: '2026-12-18',
    sourceText: source,
    wallets,
  });
  const t = r.transactions[0];
  return t ? `${t.amountMinor} ${t.currency}` : r.reasons.join();
};

describe('findings of the last LM-130 review', () => {
  it.each([
    // N1: word numbers that cannot form one number are never added up
    ['ចាយ ពីរបីពាន់រៀល', 'ពីរបីពាន់រៀល', 'KHR', 'AMBIGUOUS_AMOUNT'],
    ['ចាយ ពីរបីពាន់រៀល', 'បីពាន់រៀល', 'KHR', 'AMBIGUOUS_AMOUNT'],
    ['កាហ្វេមួយប្រាំពាន់រៀល', 'មួយប្រាំពាន់រៀល', 'KHR', 'AMBIGUOUS_AMOUNT'],
    ['កាហ្វេមួយប្រាំពាន់រៀល', 'ប្រាំពាន់រៀល', 'KHR', '5000 KHR'],
    ['ចាយ ប្រាំពាន់ប្រាំមួយពាន់រៀល', 'ប្រាំពាន់ប្រាំមួយពាន់រៀល', 'KHR', 'AMBIGUOUS_AMOUNT'],
    ['ចាយ ពីររយពាន់រៀល', 'ពីររយពាន់រៀល', 'KHR', '200000 KHR'],
    // N2: "and a half" after the currency
    ['កាហ្វេ ២ដុល្លារកន្លះ', '២ដុល្លារ', 'USD', 'AMBIGUOUS_AMOUNT'],
    ['កាហ្វេ ២ដុល្លារកន្លះ', '២ដុល្លារកន្លះ', 'USD', '250 USD'],
    ['coffee 2 dollars and a half', '2 dollars', 'USD', 'AMBIGUOUS_AMOUNT'],
    ['coffee 2 and a half dollars', '2 and a half dollars', 'USD', 'AMBIGUOUS_AMOUNT'],
    ['coffee 2 and a half dollars', '2', 'USD', 'AMBIGUOUS_AMOUNT'],
    // N3: cents and currencies written without a space
    ['coffee 2 dollars 50cents', '2 dollars', 'USD', 'AMBIGUOUS_AMOUNT'],
    ['coffee $2, 50 cents', '$2', 'USD', 'AMBIGUOUS_AMOUNT'],
    ['lunch 5000riel', '5000riel', null, '5000 KHR'],
    // N4: common spelling
    ['ចាយ 3 មុឺនរៀល', '3 មុឺនរៀល', 'KHR', '30000 KHR'],
    // N5: "$" belongs to the number after it
    ['នំ 3 $5', '3', 'USD', 'AMBIGUOUS_AMOUNT'],
    ['នំ 3 $5', '$5', 'USD', '500 USD'],
    ['បាយ 5000 រៀល $2 កាហ្វេ', '5000 រៀល', 'KHR', '5000 KHR'],
    // N6: ordinary sentences must not ask
    ['បាយ5000រៀល ទឹក50សេន', '5000រៀល', 'KHR', '5000 KHR'],
    ['បាយ $2 ទឹក 50 សេន', '$2', 'USD', '200 USD'],
    ['5000៛,2000៛', '5000៛', 'KHR', '5000 KHR'],
    ['ចាយ ប្រាំ មួយ ពាន់រៀល', 'ប្រាំមួយពាន់រៀល', 'KHR', '6000 KHR'],
    ['5000 រៀល ទៅគណនី 1234567890123', '5000 រៀល', 'KHR', '5000 KHR'],
    ['ទៅគណនី 1234567890123 ចាយ 5000 រៀល', '1234567890123', 'KHR', 'MISSING_AMOUNT'],
  ] as const)('%s, quoting %s as %s → %s', (source, span, currency, expected) => {
    expect(preview(source, span, currency)).toBe(expected);
  });

  it('a number right before "សេន" is cents; a dollar word before cents alone is unclear', () => {
    expect(findMoneySpan('កាហ្វេ 1 ដុល្លារ 50 សេន', '50')).toBeNull();
    expect(findMoneySpan('កាហ្វេ 1 ដុល្លារ 50 សេន', '1 ដុល្លារ 50 សេន')).not.toBeNull();
    expect(parseMoneyText('ដុល្លារ 50 សេន')?.ambiguous).toBe(true);
    expect(parseMoneyText('1 ដុល្លារ 50 សេន')).toEqual({
      amount: '1.5',
      currency: 'USD',
      ambiguous: false,
    });
  });

  it('N7: a spelled-out amount asks for the number and keeps the rest', () => {
    const source = 'coffee five dollars';
    expect(preview(source, 'five dollars', 'USD')).toBe('MISSING_AMOUNT');
    const ctx = pendingContext(intentFor('five dollars', 'USD'), ['MISSING_AMOUNT'], source);
    expect(ctx?.items[0]).toMatchObject({ amount: null, currency: 'USD' });
  });
});

describe('every piece of every amount: the right amount or a question', () => {
  const group = (n: number, sep: string) => String(n).replace(/\B(?=(\d{3})+(?!\d))/g, sep);
  const riel = [
    500, 1000, 1500, 5000, 12000, 15000, 20500, 45600, 100000, 250000, 1200000, 3450000,
  ];
  const cents = [50, 100, 150, 250, 1005, 1500, 2575, 120000];
  const amounts: Array<[text: string, minor: number, currency: Currency]> = [];
  for (const n of riel) {
    const words = numberToKhmerWords(n);
    for (const text of [
      `${n} រៀល`,
      `${group(n, ',')}៛`,
      `${group(n, ' ')} រៀល`,
      `${arabicToKhmerDigits(String(n))}រៀល`,
      `${n} riel`,
      `${words}រៀល`,
      `${words} រៀល`,
    ])
      amounts.push([text, n, 'KHR']);
    if (n % 1000 === 0) amounts.push([`${n / 1000} ពាន់រៀល`, n, 'KHR']);
    if (n >= 10000) amounts.push([`${n / 10000} ម៉ឺនរៀល`, n, 'KHR']);
  }
  for (const c of cents) {
    const [d, r] = [Math.floor(c / 100), c % 100];
    amounts.push([`$${d}.${String(r).padStart(2, '0')}`, c, 'USD']);
    if (r === 0) amounts.push([`$${d}`, c, 'USD'], [`${d} dollars`, c, 'USD']);
    else if (d > 0)
      amounts.push(
        [`${d} ដុល្លារ ${r} សេន`, c, 'USD'],
        [`${arabicToKhmerDigits(String(d))}ដុល្លារ${numberToKhmerWords(r)}សេន`, c, 'USD'],
        [`${d} dollars and ${r} cents`, c, 'USD'],
        [`${d} dollars ${r}cents`, c, 'USD'],
      );
    if (r === 50 && d > 0) amounts.push([`${d}ដុល្លារកន្លះ`, c, 'USD']);
  }
  const frames: Array<[string, string]> = [
    ['ថ្ងៃនេះចាយ ', ' ទិញបាយ'],
    // "កាហ្វេមួយ ពីរម៉ឺន" could be "one or two" ten-thousand, so that frame rightly asks (tested above).
    ['កាហ្វេមួយកែវ ', ''],
    ['ញ៉ាំបាយជាមួយមិត្ត ', ' ម្សិលមិញ'],
    ['នំ 3 តម្លៃ ', ''],
    ['I spent ', ' on lunch for 2 people'],
  ];

  it('never previews a wrong amount, for any quoted piece', () => {
    const wrong: string[] = [];
    let tried = 0;
    let shown = 0;
    for (const [text, minor, currency] of amounts)
      for (const [before, after] of frames) {
        const source = before + text + after;
        for (let i = 0; i < text.length; i++)
          for (let j = i + 1; j <= text.length; j++) {
            const span = text.slice(i, j);
            if (!parseMoneyText(span)) continue;
            tried++;
            const got = preview(source, span, currency);
            if (!/^\d/.test(got)) continue;
            shown++;
            if (got !== `${minor} ${currency}`) wrong.push(`${source} | ${span} → ${got}`);
          }
      }
    expect(wrong.slice(0, 20)).toEqual([]);
    expect(tried).toBeGreaterThan(10_000);
    expect(shown).toBeGreaterThan(500);
  });

  it('always accepts the complete amount, so ordinary sentences do not ask', () => {
    const asked: string[] = [];
    for (const [text, minor, currency] of amounts)
      for (const [before, after] of frames) {
        const got = preview(before + text + after, text, currency);
        if (got !== `${minor} ${currency}`) asked.push(`${before}${text}${after} → ${got}`);
      }
    expect(asked.slice(0, 20)).toEqual([]);
  });

  it('two amounts in one sentence are never mixed', () => {
    const wrong: string[] = [];
    const asked: string[] = [];
    const some = amounts.filter((_, i) => i % 5 === 0);
    for (const a of some)
      for (const b of some) {
        const source = `បាយ ${a[0]} កាហ្វេ ${b[0]}`;
        for (const [text, minor, currency] of [a, b]) {
          const got = preview(source, text, currency);
          if (got === `${minor} ${currency}`) continue;
          (/^\d/.test(got) ? wrong : asked).push(`${source} | ${text} → ${got}`);
        }
      }
    expect(wrong.slice(0, 20)).toEqual([]);
    expect(asked.slice(0, 20)).toEqual([]);
  });
});
