import { mkdirSync, writeFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { loadConfig } from '../../env';
import { aiConfigFrom } from '../config/ai.config';
import { GeminiProvider } from '../providers/gemini.provider';
import { FIXTURES } from '../providers/mock.provider';
import { normalizeTransactions, understand } from '../services/intent.service';

/**
 * REAL model evaluation. Makes paid Gemini API calls. Runs only when explicitly enabled:
 *   RUN_GEMINI_EVAL=1 GEMINI_API_KEY=... pnpm --filter @luymate/api eval:gemini
 * Excluded from `pnpm test` and CI. Results go to eval-results/ (git-ignored).
 */
const enabled = process.env.RUN_GEMINI_EVAL === '1' && Boolean(process.env.GEMINI_API_KEY);
const TODAY = '2026-12-18';
const WALLETS = [
  { id: 'w_khr', name: 'Cash', currency: 'KHR' as const },
  { id: 'w_usd', name: 'ABA', currency: 'USD' as const },
];

describe.skipIf(!enabled)('Gemini evaluation (opt-in, paid)', () => {
  it('scores the dataset', async () => {
    const cfg = loadConfig({
      APP_ENV: 'development',
      JWT_SECRET: 'eval-only-secret-0000000000000000',
      AI_PROVIDER: 'gemini',
      GEMINI_API_KEY: process.env.GEMINI_API_KEY,
      ...(process.env.GEMINI_MODEL ? { GEMINI_MODEL: process.env.GEMINI_MODEL } : {}),
    });
    const ai = aiConfigFrom(cfg);
    const provider = new GeminiProvider(cfg.GEMINI_API_KEY!, cfg.AI_TIMEOUT_MS);
    const results = [];

    for (const fixture of FIXTURES) {
      const expected = fixture.expected as typeof fixture.expected & {
        clarificationReasons?: string[];
      };
      const row: Record<string, unknown> = { id: fixture.id, expectedIntent: expected.intent };
      try {
        const { intent, usage } = await understand(provider, ai, {
          kind: 'text',
          text: fixture.input,
          today: TODAY,
        });
        row.intent = intent.intent;
        row.intentOk = intent.intent === expected.intent;
        row.tokens = usage;
        if (intent.intent === 'CREATE_EXPENSE' || intent.intent === 'CREATE_INCOME') {
          const norm = normalizeTransactions(intent, {
            today: TODAY,
            sourceText: fixture.input,
            wallets: WALLETS,
          });
          const got = norm.transactions.map((t) => `${t.amountMinor} ${t.currency}`).sort();
          const want = expected.transactions
            .filter((t) => (t as { amountMinor?: number | null }).amountMinor)
            .map((t) => `${(t as unknown as { amountMinor: number }).amountMinor} ${t.currency}`)
            .sort();
          row.amountsOk =
            expected.status === 'clarification'
              ? norm.reasons.length > 0
              : JSON.stringify(got) === JSON.stringify(want);
        }
      } catch (err) {
        row.error = err instanceof Error ? err.message : 'error';
      }
      results.push(row);
    }

    const intentAccuracy = results.filter((r) => r.intentOk).length / results.length;
    const amountRows = results.filter((r) => 'amountsOk' in r);
    const amountAccuracy =
      amountRows.filter((r) => r.amountsOk).length / Math.max(1, amountRows.length);
    mkdirSync('eval-results', { recursive: true });
    writeFileSync(
      'eval-results/latest.json',
      JSON.stringify(
        {
          model: ai.model,
          date: new Date().toISOString(),
          intentAccuracy,
          amountAccuracy,
          results,
        },
        null,
        2,
      ),
    );
    console.log(
      `intent accuracy ${(intentAccuracy * 100).toFixed(1)}%, amount accuracy ${(amountAccuracy * 100).toFixed(1)}%`,
    );
    expect(results.length).toBe(FIXTURES.length);
  });
});
