/**
 * Time rules: timestamps are stored as UTC epoch milliseconds; user-facing
 * days are calendar days in Asia/Phnom_Penh (UTC+7, no DST).
 */
export const APP_TIME_ZONE = 'Asia/Phnom_Penh';
const OFFSET_MS = 7 * 60 * 60 * 1000;
const DAY_MS = 24 * 60 * 60 * 1000;
const ISO_DATE = /^(\d{4})-(\d{2})-(\d{2})$/;

const formatter = new Intl.DateTimeFormat('en-CA', {
  timeZone: APP_TIME_ZONE,
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
});

/** Phnom Penh calendar date (YYYY-MM-DD) for a UTC instant. */
export function localDate(epochMs: number): string {
  return formatter.format(new Date(epochMs));
}

export function isIsoDate(value: string): boolean {
  const m = ISO_DATE.exec(value);
  if (!m) return false;
  const d = new Date(Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3])));
  return d.toISOString().slice(0, 10) === value;
}

export function addDays(isoDate: string, days: number): string {
  return new Date(dayStartUtc(isoDate) + OFFSET_MS + days * DAY_MS).toISOString().slice(0, 10);
}

/** UTC epoch ms of 00:00 Phnom Penh time on the given local date. */
export function dayStartUtc(isoDate: string): number {
  const m = ISO_DATE.exec(isoDate);
  if (!m || !isIsoDate(isoDate)) throw new RangeError(`Invalid date: ${isoDate}`);
  return Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3])) - OFFSET_MS;
}

export type Period = 'today' | 'yesterday' | 'this_week' | 'this_month' | 'last_month';

/** Inclusive local-date range for a named period. Weeks start on Monday. */
export function periodRange(period: Period, today: string): { from: string; to: string } {
  const [y, mo] = today.split('-').map(Number) as [number, number];
  switch (period) {
    case 'today':
      return { from: today, to: today };
    case 'yesterday': {
      const d = addDays(today, -1);
      return { from: d, to: d };
    }
    case 'this_week': {
      const weekday = new Date(dayStartUtc(today) + OFFSET_MS).getUTCDay(); // 0 = Sunday
      return { from: addDays(today, -((weekday + 6) % 7)), to: today };
    }
    case 'this_month':
      return { from: `${today.slice(0, 7)}-01`, to: today };
    case 'last_month': {
      const first = new Date(Date.UTC(y, mo - 2, 1)).toISOString().slice(0, 10);
      const last = new Date(Date.UTC(y, mo - 1, 0)).toISOString().slice(0, 10);
      return { from: first, to: last };
    }
  }
}

/** Default comparison period when only one period is named. */
export const COMPARE_DEFAULT: Record<Period, Period> = {
  today: 'yesterday',
  yesterday: 'today',
  this_week: 'this_week',
  this_month: 'last_month',
  last_month: 'this_month',
};

/** "2026-12" → { from: "2026-12-01", to: "2026-12-31" }. */
export function monthRange(month: string): { from: string; to: string } {
  const [y, m] = month.split('-').map(Number) as [number, number];
  return {
    from: `${month}-01`,
    to: new Date(Date.UTC(y, m, 0)).toISOString().slice(0, 10),
  };
}

export const isMonth = (value: string) => /^\d{4}-(0[1-9]|1[0-2])$/.test(value);
