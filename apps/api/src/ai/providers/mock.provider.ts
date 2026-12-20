import dataset from '../evaluation/fixtures/dataset.json';
import type { ModelIntent } from '../schemas/intent.schema';
import type {
  AiProvider,
  SynthesizeRequest,
  SynthesizeResult,
  UnderstandRequest,
  UnderstandResult,
} from './ai-provider';

interface FixtureTx {
  type: 'expense' | 'income';
  amountText: string | null;
  currency: 'USD' | 'KHR' | null;
  categoryKey: string;
  dayOffset: number;
}
interface FixtureCase {
  id: string;
  input: string;
  expected: {
    intent: string;
    status: string;
    transactions: FixtureTx[];
    query?: { period?: string; compareTo?: string; categoryKey?: string };
    transfer?: { fromWalletHint: string | null; toWalletHint: string | null };
    injectionSuspected?: boolean;
  };
}
export const FIXTURES = dataset.cases as FixtureCase[];

/** Build the model output a well-behaved model would return for a fixture. */
export function fixtureToModelIntent(
  c: FixtureCase,
  transcript: string | null = null,
): ModelIntent {
  const e = c.expected;
  return {
    intent: e.intent as ModelIntent['intent'],
    confidence: e.intent === 'UNKNOWN' ? 0.2 : 0.95,
    language: 'km',
    transcript,
    transactions: e.transactions.map((t) => ({
      type: t.type,
      amountText: t.amountText,
      amount: null, // force the backend parser path
      currency: t.currency,
      categoryKey: t.categoryKey as ModelIntent['transactions'][number]['categoryKey'],
      description: null,
      dayOffset: t.dayOffset,
      isoDate: null,
      walletHint: null,
    })),
    query: e.query
      ? {
          period: (e.query.period ?? null) as never,
          compareTo: (e.query.compareTo ?? null) as never,
          categoryKey: (e.query.categoryKey ?? null) as never,
        }
      : null,
    transfer: e.transfer ?? null,
    clarificationNeeded: e.status === 'clarification',
    injectionSuspected: e.injectionSuspected ?? false,
  };
}

export interface MockHandlers {
  understand?: (req: UnderstandRequest) => Promise<UnderstandResult>;
  synthesize?: (req: SynthesizeRequest) => Promise<SynthesizeResult>;
}

/**
 * Free, deterministic provider for local development and tests.
 * Default behaviour: text matching a dataset fixture returns that fixture's ideal output;
 * other text returns UNKNOWN; audio returns fixture km-001; images return a fictional receipt.
 */
export class MockProvider implements AiProvider {
  readonly name = 'mock';
  calls = { understand: 0, synthesize: 0 };

  constructor(private readonly handlers: MockHandlers = {}) {}

  async understand(req: UnderstandRequest): Promise<UnderstandResult> {
    this.calls.understand++;
    if (this.handlers.understand) return this.handlers.understand(req);
    return {
      rawText: JSON.stringify(defaultIntent(req)),
      usage: { inputTokens: 0, outputTokens: 0 },
    };
  }

  async synthesize(req: SynthesizeRequest): Promise<SynthesizeResult> {
    this.calls.synthesize++;
    if (this.handlers.synthesize) return this.handlers.synthesize(req);
    // 100 ms of silence, 24 kHz 16-bit mono PCM, like Gemini's raw output.
    return { audio: new Uint8Array(4_800), mimeType: 'audio/L16;codec=pcm;rate=24000', usage: {} };
  }
}

function defaultIntent(req: UnderstandRequest): ModelIntent {
  if (req.media?.mimeType.startsWith('audio/')) {
    const c = FIXTURES.find((f) => f.id === 'km-001')!;
    return fixtureToModelIntent(c, c.input);
  }
  if (req.media?.mimeType.startsWith('image/')) {
    return {
      ...fixtureToModelIntent(FIXTURES.find((f) => f.id === 'en-006')!),
      transactions: [
        {
          type: 'expense',
          amountText: '$4.50',
          amount: '4.50',
          currency: 'USD',
          categoryKey: 'food',
          description: 'Receipt (mock)',
          dayOffset: 0,
          isoDate: null,
          walletHint: null,
        },
      ],
    };
  }
  const text = /<user_input>\n([\s\S]*)\n<\/user_input>/.exec(req.userPrompt)?.[1]?.trim();
  const match = FIXTURES.find((f) => f.input === text);
  if (match) return fixtureToModelIntent(match);
  return {
    intent: 'UNKNOWN',
    confidence: 0.1,
    language: 'mixed',
    transcript: null,
    transactions: [],
    query: null,
    clarificationNeeded: true,
    injectionSuspected: false,
  };
}
