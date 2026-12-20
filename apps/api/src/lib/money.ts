/**
 * Money rules (see AGENTS.md "Financial rules"):
 * - Amounts are integer minor units: USD = cents, KHR = whole riel.
 * - Never use floating-point arithmetic on money; decimals are parsed as strings.
 * - Never combine currencies without an explicit conversion.
 */
export const CURRENCIES = ['USD', 'KHR'] as const;
export type Currency = (typeof CURRENCIES)[number];

export const MINOR_DIGITS: Record<Currency, number> = { USD: 2, KHR: 0 };

/** Sanity ceiling per single transaction, in minor units. */
export const MAX_TRANSACTION_MINOR: Record<Currency, number> = {
  USD: 100_000_000, // $1,000,000.00
  KHR: 4_000_000_000, // ៛4,000,000,000
};

export class MoneyError extends Error {}

const DECIMAL = /^(\d+)(?:\.(\d+))?$/;

/** "12.50" + USD -> 1250. Rejects excess precision instead of rounding. */
export function toMinorUnits(decimal: string, currency: Currency): number {
  const match = DECIMAL.exec(decimal.trim());
  if (!match) throw new MoneyError(`Invalid amount: ${decimal}`);
  const [, whole, fraction = ''] = match;
  const digits = MINOR_DIGITS[currency];
  const trimmed = fraction.replace(/0+$/, '');
  if (trimmed.length > digits) {
    throw new MoneyError(`${currency} supports at most ${digits} decimal places`);
  }
  const minor = Number(whole + trimmed.padEnd(digits, '0'));
  if (!Number.isSafeInteger(minor)) throw new MoneyError('Amount too large');
  return minor;
}

/** 1250 + USD -> "12.50"; 12000 + KHR -> "12000". */
export function fromMinorUnits(minor: number, currency: Currency): string {
  assertMinor(minor);
  const digits = MINOR_DIGITS[currency];
  if (digits === 0) return String(minor);
  const s = String(minor).padStart(digits + 1, '0');
  return `${s.slice(0, -digits)}.${s.slice(-digits)}`;
}

export function formatMoney(minor: number, currency: Currency): string {
  const [whole, fraction] = fromMinorUnits(minor, currency).split('.');
  const grouped = whole!.replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  return currency === 'USD' ? `$${grouped}.${fraction}` : `${grouped} ៛`;
}

/** Totals per currency. Never adds USD to KHR. */
export function sumByCurrency(
  items: Iterable<{ amountMinor: number; currency: Currency }>,
): Record<Currency, number> {
  const totals: Record<Currency, number> = { USD: 0, KHR: 0 };
  for (const { amountMinor, currency } of items) {
    assertMinor(amountMinor);
    totals[currency] += amountMinor;
    if (!Number.isSafeInteger(totals[currency])) throw new MoneyError('Total overflow');
  }
  return totals;
}

function assertMinor(minor: number): void {
  if (!Number.isSafeInteger(minor)) throw new MoneyError(`Not an integer minor amount: ${minor}`);
}
