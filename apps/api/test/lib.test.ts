import { describe, expect, it } from 'vitest';
import { normalizeForSpeech, toWav } from '../src/ai/services/speech.service';
import { loadConfig } from '../src/env';
import { pcmToWav, sniffAudio, wavDurationMs } from '../src/lib/audio';
import { addDays, localDate, periodRange } from '../src/lib/dates';
import { numberToKhmerWords, parseMoneyText } from '../src/lib/khmer-number';
import { formatMoney, fromMinorUnits, sumByCurrency, toMinorUnits } from '../src/lib/money';

describe('money', () => {
  it('converts decimals to integer minor units without floats', () => {
    expect(toMinorUnits('2', 'USD')).toBe(200);
    expect(toMinorUnits('4.50', 'USD')).toBe(450);
    expect(toMinorUnits('0.10', 'USD')).toBe(10);
    expect(toMinorUnits('12000', 'KHR')).toBe(12000);
    expect(toMinorUnits('12000.00', 'KHR')).toBe(12000);
  });
  it('rejects excess precision instead of rounding', () => {
    expect(() => toMinorUnits('3.255', 'USD')).toThrow();
    expect(() => toMinorUnits('100.5', 'KHR')).toThrow();
    expect(() => toMinorUnits('-1', 'USD')).toThrow();
  });
  it('formats and round-trips', () => {
    expect(fromMinorUnits(5, 'USD')).toBe('0.05');
    expect(formatMoney(123456, 'USD')).toBe('$1,234.56');
    expect(formatMoney(1500000, 'KHR')).toBe('1,500,000 ៛');
  });
  it('never adds USD to KHR', () => {
    const totals = sumByCurrency([
      { amountMinor: 200, currency: 'USD' },
      { amountMinor: 8000, currency: 'KHR' },
      { amountMinor: 50, currency: 'USD' },
    ]);
    expect(totals).toEqual({ USD: 250, KHR: 8000 });
  });
});

describe('Khmer money parsing', () => {
  it.each([
    ['១២០០០ រៀល', '12000', 'KHR'],
    ['បីម៉ឺនរៀល', '30000', 'KHR'],
    ['៣ម៉ឺន', '30000', null],
    ['មួយម៉ឺនប្រាំពាន់រៀល', '15000', 'KHR'],
    ['មួយម៉ឺនកន្លះ', '15000', null],
    ['មួយលានប្រាំសែនរៀល', '1500000', 'KHR'],
    ['ប្រាំរយ', '500', null],
    ['ម្ភៃប្រាំពាន់', '25000', null],
    ['1.5 ម៉ឺនរៀល', '15000', 'KHR'],
    ['$2', '2', 'USD'],
    ['$1.75', '1.75', 'USD'],
    ['1,200 USD', '1200', 'USD'],
    ['៩០០ ដុល្លារ', '900', 'USD'],
    ['២ ដុល្លារ ៥០ សេន', '2.5', 'USD'],
    ['6000៛', '6000', 'KHR'],
    ['8000 riel', '8000', 'KHR'],
  ])('%s -> %s %s', (text, amount, currency) => {
    const parsed = parseMoneyText(text);
    expect(parsed).toMatchObject({ amount, currency, ambiguous: false });
  });

  it('reads space thousands separators and cents-only amounts (review fixes)', () => {
    expect(parseMoneyText('12 000 រៀល')).toMatchObject({
      amount: '12000',
      currency: 'KHR',
      ambiguous: false,
    });
    expect(parseMoneyText('១ ២០០ ០០០ រៀល')).toMatchObject({ amount: '1200000', ambiguous: false });
    expect(parseMoneyText('50 សេន')).toMatchObject({
      amount: '0.5',
      currency: 'USD',
      ambiguous: false,
    });
    expect(parseMoneyText('75 cents')).toMatchObject({ amount: '0.75', currency: 'USD' });
    expect(parseMoneyText('12 0 រៀល')?.ambiguous).toBe(true);
  });

  it('flags ambiguity instead of guessing', () => {
    expect(parseMoneyText('12.000 រៀល')?.ambiguous).toBe(true);
    expect(parseMoneyText('$5 រៀល')?.ambiguous).toBe(true);
    expect(parseMoneyText('no number here')).toBeNull();
  });

  it('numberToKhmerWords round-trips through the parser', () => {
    expect(numberToKhmerWords(12000)).toBe('មួយម៉ឺនពីរពាន់');
    for (const n of [
      0, 1, 7, 10, 15, 99, 100, 250, 1005, 12000, 30000, 99999, 150000, 1500000, 25_000_000,
      1_234_567,
    ]) {
      expect(parseMoneyText(numberToKhmerWords(n))?.amount).toBe(String(n));
    }
  });
});

describe('dates (Asia/Phnom_Penh)', () => {
  it('uses the Phnom Penh calendar day', () => {
    expect(localDate(Date.UTC(2026, 11, 17, 16, 59))).toBe('2026-12-17');
    expect(localDate(Date.UTC(2026, 11, 17, 17, 0))).toBe('2026-12-18');
  });
  it('resolves periods', () => {
    expect(addDays('2026-03-01', -1)).toBe('2026-02-28');
    expect(periodRange('this_week', '2026-12-18')).toEqual({
      from: '2026-12-14',
      to: '2026-12-18',
    });
    expect(periodRange('last_month', '2026-01-10')).toEqual({
      from: '2025-12-01',
      to: '2025-12-31',
    });
  });
});

describe('audio helpers', () => {
  it('wraps PCM as WAV and reads its duration', () => {
    const wav = pcmToWav(new Uint8Array(48_000), 24_000); // 1 s of 16-bit mono
    expect(sniffAudio(wav)).toBe('audio/wav');
    expect(wavDurationMs(wav)).toBe(1000);
    expect(toWav(new Uint8Array(4800), 'audio/L16;codec=pcm;rate=24000').length).toBe(4844);
    expect(toWav(wav, 'audio/wav')).toBe(wav);
  });
  it('rejects unknown bytes', () => {
    expect(sniffAudio(new TextEncoder().encode('definitely not audio'))).toBeNull();
  });
});

describe('speech normalization keeps exact amounts', () => {
  it('Khmer', () => {
    expect(normalizeForSpeech('$២.៥០', 'km')).toBe('ពីរដុល្លារ ហាសិបសេន');
    expect(normalizeForSpeech('១២,០០០ ៛', 'km')).toBe('មួយម៉ឺនពីរពាន់រៀល');
  });
  it('leaves numbers beyond safe-integer range as digits instead of throwing', () => {
    expect(normalizeForSpeech('12345678901234567890', 'km')).toContain('1234567890123456');
  });
  it('English', () => {
    expect(normalizeForSpeech('You spent $2.50 and 8,000 ៛ today.', 'en')).toBe(
      'You spent 2 dollars 50 cents and 8000 riel today.',
    );
  });
});

describe('config validation', () => {
  const base = { APP_ENV: 'test', JWT_SECRET: 'x'.repeat(32) };
  it('requires a Gemini key only when Gemini is selected', () => {
    expect(loadConfig({ ...base }).AI_PROVIDER).toBe('mock');
    expect(() => loadConfig({ ...base, AI_PROVIDER: 'gemini' })).toThrow(/GEMINI_API_KEY/);
  });
  it('never echoes secret values', () => {
    expect(() => loadConfig({ APP_ENV: 'test', JWT_SECRET: 'short-secret-value' })).toThrow(
      /^Invalid configuration: JWT_SECRET$/,
    );
  });
  it('forbids the mock provider in production', () => {
    expect(() => loadConfig({ ...base, APP_ENV: 'production' })).toThrow(/AI_PROVIDER/);
  });
});
