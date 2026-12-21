import type { Currency } from './money';

/**
 * Deterministic parsing of Khmer / English money expressions.
 * The backend re-derives amounts from the model's verbatim `amountText`
 * so that AI output is never the only source of a financial number.
 */

const KHMER_DIGITS = '០១២៣៤៥៦៧៨៩';

export function khmerToArabicDigits(text: string): string {
  return text.replace(/[០-៩]/g, (d) => String(KHMER_DIGITS.indexOf(d)));
}

export function arabicToKhmerDigits(text: string): string {
  return text.replace(/[0-9]/g, (d) => KHMER_DIGITS[Number(d)]!);
}

const UNITS: Record<string, number> = {
  សូន្យ: 0,
  មួយ: 1,
  ពីរ: 2,
  បី: 3,
  បួន: 4,
  ប្រាំ: 5,
  ប្រាំមួយ: 6,
  ប្រាំពីរ: 7,
  ប្រាំបី: 8,
  ប្រាំបួន: 9,
  ដប់: 10,
  ម្ភៃ: 20,
  សាមសិប: 30,
  សែសិប: 40,
  ហាសិប: 50,
  ហុកសិប: 60,
  ចិតសិប: 70,
  ប៉ែតសិប: 80,
  កៅសិប: 90,
};
const MULTIPLIERS: Record<string, number> = {
  រយ: 100,
  ពាន់: 1_000,
  ម៉ឺន: 10_000,
  មុឺន: 10_000, // common typed spelling of ម៉ឺន
  សែន: 100_000,
  លាន: 1_000_000,
};
const HALF = 'កន្លះ';
const WORDS = [...Object.keys(UNITS), ...Object.keys(MULTIPLIERS), HALF].sort(
  (a, b) => b.length - a.length,
);

const USD_MARKERS = /\$|(?<![a-z])usd\b|(?<![a-z])dollars?\b|ដុល្លារ|ដុល្លា|ដុលា/i;
const KHR_MARKERS = /៛|(?<![a-z])khr\b|(?<![a-z])riels?\b|រៀល/i;
const CENT_MARKERS = /(?<![a-z])cents?\b|សេន/i;
// Thousands separators: "12,000" or "12 000" (space + exactly three digits).
const DIGITS = /^(\d{1,3}(?:,\d{3})+|\d{1,3}(?: \d{3})+(?!\d)|\d+)(?:\.(\d+))?/;

/** Internal fixed-point scale: 4 decimal places, exact integer arithmetic. */
const SCALE = 10_000;

type Token =
  | { kind: 'num'; value: number; dotted: boolean; digits: boolean }
  | { kind: 'mult'; m: number }
  | { kind: 'half' };

export interface ParsedMoney {
  /** Canonical decimal string, e.g. "2.5" or "30000". */
  amount: string;
  currency: Currency | null;
  /** True when the text is unclear (both currencies, "12.000" riel, ...). */
  ambiguous: boolean;
}

export function detectCurrencies(text: string): Currency[] {
  const found: Currency[] = [];
  if (USD_MARKERS.test(text)) found.push('USD');
  if (KHR_MARKERS.test(text)) found.push('KHR');
  return found;
}

/** Parse a short money span like "១២០០០ រៀល", "$2", "បីម៉ឺនរៀល", "1.5 លាន". */
export function parseMoneyText(raw: string): ParsedMoney | null {
  const text = khmerToArabicDigits(raw.normalize('NFC').replace(/[\u200b\u200c\u200d]/g, ''));
  const tokens = tokenize(text);
  if (!tokens) return null;
  const { main, rest } = tokens;
  let value = evaluate(main);
  if (value === null) return null;

  const currencies = detectCurrencies(text);
  let ambiguous = currencies.length > 1;
  const currency = currencies.length === 1 ? currencies[0]! : null;

  // "2 ដុល្លារ 50 សេន" -> 2.50
  const hasCents = CENT_MARKERS.test(text);
  if (rest.length === 0 && hasCents && currencies.length === 0) {
    // "50 សេន" / "50 cents" alone means $0.50.
    if (value >= 100 * SCALE || value % SCALE !== 0) return null;
    return { amount: scaledToDecimal(value / 100), currency: 'USD', ambiguous };
  }
  // "ដុល្លារ 50 សេន" alone: is 50 dollars or cents? Never guess.
  if (rest.length === 0 && hasCents && currency === 'USD') ambiguous = true;
  if (rest.length > 0 && hasCents && currency === 'USD') {
    const cents = evaluate(rest);
    if (cents === null || cents >= 100 * SCALE || cents % SCALE !== 0) return null;
    value += cents / 100;
  } else if (
    currency === 'USD' &&
    rest.length === 1 &&
    rest[0]!.kind === 'half' &&
    main.every((tok) => tok.kind === 'num')
  ) {
    value += SCALE / 2; // "២ដុល្លារកន្លះ" = 2.50
  } else if (rest.length > 0) {
    ambiguous = true; // a second number we do not understand
  }

  // "12.000 រៀល" could mean twelve thousand or twelve: never guess.
  // Two bare numbers side by side ("12 0", "5 20") have no reliable reading.
  if (
    main.some(
      (tok, i) =>
        tok.kind === 'num' && main[i + 1]?.kind === 'num' && !isWordUnit(tok, main[i + 1]!),
    )
  ) {
    ambiguous = true;
  }
  // "15k" or "15 thousand" would otherwise read as 15.
  if (SCALED.test(text) || /(?<![a-z])half\b/i.test(text)) ambiguous = true;
  if (!multipliersDescend(main)) ambiguous = true;
  const only = main.length === 1 ? main[0] : undefined;
  if (only?.kind === 'num' && only.dotted && currency !== 'USD') ambiguous = true;

  return { amount: scaledToDecimal(value), currency, ambiguous };
}

/**
 * Word numbers combine only as a ten plus a unit (ម្ភៃ + ប្រាំ = 25) or as ប្រាំ + one to four written
 * apart (ប្រាំ មួយ = 6). "ពីរបី" is "two or three" and "មួយ ប្រាំពាន់" is one item and 5,000: never a sum.
 */
function isWordUnit(a: Token, b: Token): boolean {
  if (a.kind !== 'num' || b.kind !== 'num' || a.digits || b.digits) return false;
  const [x, y] = [a.value / SCALE, b.value / SCALE];
  return (x >= 10 && y >= 1 && y <= 9) || (x === 5 && y >= 1 && y <= 4);
}

/** "ប្រាំពាន់ប្រាំមួយពាន់" is "5 to 6 thousand", not 11,000: each scale may be used once, going down. */
function multipliersDescend(tokens: Token[]): boolean {
  let last = Infinity;
  let hundreds = 0;
  let millions = 0;
  for (const t of tokens) {
    if (t.kind !== 'mult') continue;
    if (t.m === 100) {
      if (++hundreds > 1) return false;
    } else if (t.m === 1_000_000) {
      if (++millions > 1) return false;
      last = Infinity;
      hundreds = 0;
    } else {
      if (t.m >= last) return false;
      last = t.m;
      hundreds = 0;
    }
  }
  return true;
}

function tokenize(text: string): { main: Token[]; rest: Token[] } | null {
  const groups = scan(text);
  if (!groups || groups.length === 0) return null;
  return {
    main: groups[0]!.map((t) => t.token),
    rest: groups
      .slice(1)
      .flat()
      .map((t) => t.token),
  };
}

interface Located {
  token: Token;
  start: number;
  end: number;
}

/**
 * Every number in the text with its position; tokens separated only by spaces share a group.
 * An unreadable number (too long, too precise) makes the result null, or, with `keepUnreadable`, stays
 * as a value nothing equals, so an account number elsewhere in the sentence does no harm.
 */
function scan(text: string, keepUnreadable = false): Located[][] | null {
  const groups: Located[][] = [];
  let current: Located[] = [];
  const push = (token: Token, start: number, length: number) =>
    current.push({ token, start, end: start + length });
  let i = 0;
  while (i < text.length) {
    const slice = text.slice(i);
    const digits = DIGITS.exec(slice);
    if (digits) {
      const [whole, intPart, frac = ''] = digits;
      const intValue = Number(intPart!.replace(/[, ]/g, ''));
      const exact = intValue * SCALE + Number(frac.padEnd(4, '0'));
      const readable = frac.length <= 4 && Number.isSafeInteger(exact);
      if (!readable && !keepUnreadable) return null;
      const value = readable ? exact : NaN;
      push({ kind: 'num', value, dotted: frac.length === 3, digits: true }, i, whole.length);
      i += whole.length;
      continue;
    }
    const word = WORDS.find((w) => slice.startsWith(w));
    if (word) {
      const token: Token =
        word === HALF
          ? { kind: 'half' }
          : word in MULTIPLIERS
            ? { kind: 'mult', m: MULTIPLIERS[word]! }
            : { kind: 'num', value: UNITS[word]! * SCALE, dotted: false, digits: false };
      push(token, i, word.length);
      i += word.length;
      continue;
    }
    // Spaces keep a number together; anything else ends the current group.
    if (!/\s/.test(text[i]!) && current.length > 0) {
      groups.push(current);
      current = [];
    }
    i += 1;
  }
  if (current.length > 0) groups.push(current);
  return groups;
}

const clean = (text: string) =>
  khmerToArabicDigits(text.normalize('NFC').replace(/[\u200b\u200c\u200d]/g, '')).toLowerCase();

const starts = (re: RegExp) => new RegExp(`^\\s*(?:${re.source})`, 'i');
const JOINER = '\\s*,?\\s*(?:and|និង)?\\s*';
const WORDS_RE = WORDS.join('|');
const ANY_NUMBER = `(?:\\d+|(?:(?:${WORDS.join('|')})\\s*)+)`;
/** "… 50 cents" right after a dollar amount, and "2 dollars and …" right before a cents amount. */
const CENTS_NEXT = new RegExp(
  `^\\s*(?:${USD_MARKERS.source})?${JOINER}${ANY_NUMBER}\\s*(?:${CENT_MARKERS.source})`,
  'i',
);
const DOLLARS_BEFORE = new RegExp(
  `(?:${USD_MARKERS.source})${JOINER}$|\\$\\s*[\\d.]+${JOINER}$`,
  'i',
);
/** "2 dollars" of "2 dollars and a half" or "២ដុល្លារកន្លះ". */
const HALF_NEXT = new RegExp(
  `^\\s*(?:${USD_MARKERS.source}|${KHR_MARKERS.source})?\\s*(?:(?:និង\\s*)?${HALF}|(?:and\\s+)?(?:a\\s+)?half\\b)`,
  'i',
);
/** Markers after a number. A "$" followed by digits belongs to the next number ("3 $5"). */
const USD_AFTER = starts(new RegExp(USD_MARKERS.source.replace('\\$', '\\$(?!\\s*\\d)')));
const KHR_AFTER = starts(KHR_MARKERS);

/** Numbers of one group that can be read together: "មួយ 5000" (one … 5000) is two, "ម្ភៃប្រាំ" is one. */
function readable(groups: Located[][]): Located[][] {
  return groups.flatMap((group) => {
    const out: Located[][] = [[]];
    group.forEach((t, i) => {
      const prev = group[i - 1];
      if (prev?.token.kind === 'num' && t.token.kind === 'num' && !isWordUnit(prev.token, t.token))
        out.push([]);
      out[out.length - 1]!.push(t);
    });
    return out;
  });
}

export interface SpanInSource {
  /** Currency written directly next to the span in the source. */
  adjacent: Currency | null;
  /** How many separate numbers the source contains. */
  numbers: number;
}

/**
 * Finds the model's "verbatim" money span in the user's words. The span must cover whole numbers:
 * "5000" is not in "15000", "$1" is not in "$1.50", "ពីរពាន់" is not in "មួយម៉ឺនពីរពាន់", and
 * "15000" is not in "1 5000". Returns null when it is not there, so the caller asks the user.
 */
export function findMoneySpan(sourceRaw: string, spanRaw: string): SpanInSource | null {
  const source = clean(sourceRaw);
  const span = clean(spanRaw);
  const sourceGroups = scan(source, true);
  const spanGroups = scan(span);
  if (!sourceGroups || !spanGroups || spanGroups.length === 0) return null;
  const numbers = readable(sourceGroups);
  const value = (g: Located[]) => evaluate(g.map((t) => t.token));
  const signature = (groups: Located[][]) => JSON.stringify(groups.map(value));
  const wanted = signature(readable(spanGroups));
  const spanCurrencies = detectCurrencies(span);
  const markers = [USD_MARKERS, KHR_MARKERS, CENT_MARKERS].flatMap((re) =>
    [...source.matchAll(new RegExp(re.source, 'gi'))].map(
      (m) => [m.index, m.index + m[0].length] as const,
    ),
  );

  // Compare without spaces, remembering where each character came from.
  const index: number[] = [];
  for (let i = 0; i < source.length; i++) if (!/\s/.test(source[i]!)) index.push(i);
  const compact = index.map((i) => source[i]).join('');
  const needle = span.replace(/\s/g, '');
  for (let at = compact.indexOf(needle); at !== -1; at = compact.indexOf(needle, at + 1)) {
    const start = index[at]!;
    const end = index[at + needle.length - 1]! + 1;
    // Never inside a word: a Khmer vowel or sign cannot start or follow a span, and a currency word
    // ("ដុល្លារ") is either quoted whole or not at all.
    if (/^\p{M}/u.test(source.slice(start)) || /^\p{M}/u.test(source.slice(end))) continue;
    // Nor inside an English word: "1 dollars an" of "1 dollars and 50 cents".
    if (/[a-z]/.test(source[start - 1] ?? '') && /[a-z]/.test(source[start]!)) continue;
    if (/[a-z]/.test(source[end - 1]!) && /[a-z]/.test(source[end] ?? '')) continue;
    if (markers.some(([s, e]) => s < end && e > start && (s < start || e > end))) continue;
    const touched = numbers.filter((g) => g[0]!.start < end && g[g.length - 1]!.end > start);
    const whole = touched.every((g) => g[0]!.start >= start && g[g.length - 1]!.end <= end);
    if (!whole || signature(touched) !== wanted) continue;
    const before = source.slice(0, start);
    const after = source.slice(end);
    // "1" of "1,50", but "5000៛,2000៛" is a list.
    if (/\d/.test(source[end - 1]!) && /^[.,]\d/.test(after)) continue;
    if (/\d/.test(source[start]!) && /\d[.,]$/.test(before)) continue;
    if (/\d\s*[-–~]\s*$/.test(before) || /^\s*[-–~]\s*\d/.test(after)) continue; // "3" of "2-3"
    if (startsWithScale(after)) continue; // "15" of "15 thousand"
    if (HALF_NEXT.test(after)) continue;
    const spanHasCents = CENT_MARKERS.test(span);
    if (!spanHasCents && CENTS_NEXT.test(after)) continue; // "2 dollars" of "2 dollars 50 cents"
    // "ដុល្លារ 50" of "1 ដុល្លារ 50 សេន": 50 is cents, and the currency word belongs to the 1 before it.
    if (!spanHasCents && starts(CENT_MARKERS).test(after)) continue;
    if (
      /^\s*[^\s$៛\d]/.test(span) &&
      starts(new RegExp(`${USD_MARKERS.source}|${KHR_MARKERS.source}`, 'i')).test(span)
    ) {
      if (new RegExp(`(?:\\d|${WORDS_RE})\\s*$`).test(before)) continue;
    }
    if (spanHasCents && !USD_MARKERS.test(span) && DOLLARS_BEFORE.test(before)) continue;
    // "three thousand" of "ពីរបីពាន់" (two or three thousand): a range, not an amount.
    const first = touched[0]!;
    const left = numbers[numbers.indexOf(first) - 1];
    const leftLast = left?.[left.length - 1];
    if (
      leftLast?.token.kind === 'num' &&
      first[0]!.token.kind === 'num' &&
      !leftLast.token.digits &&
      !first[0]!.token.digits &&
      isRange(leftLast.token.value / SCALE, first[0]!.token.value / SCALE) &&
      source.slice(leftLast.end, first[0]!.start).trim() === ''
    )
      continue;
    const next = USD_AFTER.test(after) ? 'USD' : KHR_AFTER.test(after) ? 'KHR' : null;
    // "$ 5000" of "2 $ 5000 riel": the marker belongs to the other number.
    if (next && spanCurrencies.length > 0 && !spanCurrencies.includes(next)) continue;
    const previous = /(?<!\d\s*)\$\s*$/.test(before) ? 'USD' : null;
    return { adjacent: next ?? previous, numbers: numbers.length };
  }
  return null;
}

/** "ពីរបី" (2-3) and "ម្ភៃសាមសិប" (20-30) are ranges; "មួយ ប្រាំពាន់" is one item and 5,000. */
const isRange = (a: number, b: number) =>
  (a + 1 === b && b <= 10) || (a >= 10 && b > a && a % 10 === 0 && b % 10 === 0);

/** English scale words the parser does not support: "15k", "15 thousand". */
const startsWithScale = (text: string) =>
  /^\s*(?:k|m|mil|mln|thousands?|millions?|hundreds?)\b/.test(text);
const SCALED = /\d\s*(?:k|m|mil|mln|thousands?|millions?|hundreds?)\b/i;

function evaluate(tokens: Token[]): number | null {
  let total = 0;
  let current = 0;
  let lastMult: number | null = null;
  for (const t of tokens) {
    if (t.kind === 'num') {
      current += t.value;
    } else if (t.kind === 'mult') {
      if (t.m === 100) {
        current = (current || SCALE) * 100;
      } else if (t.m === 1_000_000) {
        total = (total + current || SCALE) * t.m;
        current = 0;
      } else {
        total += (current || SCALE) * t.m;
        current = 0;
      }
      lastMult = t.m;
    } else {
      if (lastMult === null) return null;
      if (lastMult === 100) current += (100 * SCALE) / 2;
      else total += (lastMult * SCALE) / 2;
    }
  }
  const value = total + current;
  return Number.isSafeInteger(value) ? value : null;
}

function scaledToDecimal(value: number): string {
  const whole = Math.floor(value / SCALE);
  const frac = String(value % SCALE)
    .padStart(4, '0')
    .replace(/0+$/, '');
  return frac ? `${whole}.${frac}` : String(whole);
}

const UNIT_WORDS = ['', 'មួយ', 'ពីរ', 'បី', 'បួន', 'ប្រាំ', 'ប្រាំមួយ', 'ប្រាំពីរ', 'ប្រាំបី', 'ប្រាំបួន'];
const TEN_WORDS = ['', 'ដប់', 'ម្ភៃ', 'សាមសិប', 'សែសិប', 'ហាសិប', 'ហុកសិប', 'ចិតសិប', 'ប៉ែតសិប', 'កៅសិប'];

/** 12000 -> "មួយម៉ឺនពីរពាន់". Used to make TTS pronounce exact amounts. */
export function numberToKhmerWords(n: number): string {
  if (!Number.isSafeInteger(n) || n < 0) throw new RangeError(`Unsupported number: ${n}`);
  if (n === 0) return 'សូន្យ';
  const millions = Math.floor(n / 1_000_000);
  const below = n % 1_000_000;
  return (millions > 0 ? `${numberToKhmerWords(millions)}លាន` : '') + belowMillion(below);
}

function belowMillion(n: number): string {
  const parts: Array<[number, string]> = [
    [Math.floor(n / 100_000) % 10, 'សែន'],
    [Math.floor(n / 10_000) % 10, 'ម៉ឺន'],
    [Math.floor(n / 1_000) % 10, 'ពាន់'],
    [Math.floor(n / 100) % 10, 'រយ'],
  ];
  let out = '';
  for (const [digit, word] of parts) if (digit > 0) out += UNIT_WORDS[digit] + word;
  out += TEN_WORDS[Math.floor(n / 10) % 10]! + UNIT_WORDS[n % 10]!;
  return out;
}

const FILLERS = /\b(?:in|it'?s|it is|is)\b|ជា|គឺ|បាទ|ចាស/gi;

/**
 * True when the text is only an amount and/or a currency ("រៀល", "riel", "$", "៥០០០", "5000 រៀល"),
 * i.e. a reply to "how much?" or "riel or dollars?" rather than a new request.
 */
export function isBareMoneyAnswer(raw: string): boolean {
  let text = khmerToArabicDigits(raw.normalize('NFC').replace(/[\u200b\u200c\u200d]/g, ''));
  const hasMoney =
    /\d/.test(text) || detectCurrencies(text).length > 0 || WORDS.some((w) => text.includes(w));
  if (!hasMoney) return false;
  for (const re of [USD_MARKERS, KHR_MARKERS, CENT_MARKERS])
    text = text.replace(new RegExp(re.source, 'gi'), ' ');
  for (const w of WORDS) text = text.replaceAll(w, ' ');
  return text.replace(FILLERS, ' ').replace(/[\d.,\s?!។]/g, '') === '';
}
