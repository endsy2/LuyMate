import { describe, expect, it } from 'vitest';
import { aiConfigFrom } from '../config/ai.config';
import { loadConfig } from '../../env';
import { FIXTURES, MockProvider } from '../providers/mock.provider';
import { normalizeTransactions, understand } from '../services/intent.service';

/**
 * Deterministic contract test over the evaluation dataset: the mock returns each fixture's ideal
 * model output, and the backend must turn it into exactly the expected amounts, currencies,
 * dates and clarifications. This checks our parsing/normalization, not the model.
 */
const TODAY = '2026-12-18';
const WALLETS = [
  { id: 'w_khr', name: 'Cash', currency: 'KHR' as const },
  { id: 'w_usd', name: 'ABA', currency: 'USD' as const },
];
const ai = aiConfigFrom(
  loadConfig({ APP_ENV: 'test', JWT_SECRET: 'x'.repeat(32), AI_RETRY_BASE_MS: '0' }),
);
const CREATE = new Set(['CREATE_EXPENSE', 'CREATE_INCOME']);

describe('evaluation dataset', () => {
  it('has at least 30 cases covering Khmer, English and mixed input', () => {
    expect(FIXTURES.length).toBeGreaterThanOrEqual(30);
    for (const lang of ['km', 'en', 'mixed']) {
      expect(
        FIXTURES.filter((f) => (f as unknown as { language: string }).language === lang).length,
      ).toBeGreaterThanOrEqual(8);
    }
    expect(new Set(FIXTURES.map((f) => f.id)).size).toBe(FIXTURES.length);
  });

  it.each(FIXTURES.map((f) => [f.id, f] as const))('%s', async (_, fixture) => {
    const { intent } = await understand(new MockProvider(), ai, {
      kind: 'text',
      text: fixture.input,
      today: TODAY,
    });
    expect(intent.intent).toBe(fixture.expected.intent);
    if (!CREATE.has(intent.intent)) return;

    const result = normalizeTransactions(intent, {
      today: TODAY,
      sourceText: fixture.input,
      wallets: WALLETS,
    });
    const expected = fixture.expected as typeof fixture.expected & {
      clarificationReasons?: string[];
    };
    if (fixture.expected.status === 'clarification') {
      expect(result.reasons).toEqual(expected.clarificationReasons);
      expect(result.transactions).toEqual([]);
      return;
    }
    expect(result.reasons).toEqual([]);
    expect(
      result.transactions.map((t) => ({
        type: t.type,
        amountMinor: t.amountMinor,
        currency: t.currency,
        categoryKey: t.categoryKey,
        localDate: t.localDate,
      })),
    ).toEqual(
      fixture.expected.transactions.map((t) => ({
        type: t.type,
        amountMinor: (t as unknown as { amountMinor: number }).amountMinor,
        currency: t.currency,
        categoryKey: t.categoryKey,
        localDate: t.dayOffset === -1 ? '2026-12-17' : TODAY,
      })),
    );
  });
});
