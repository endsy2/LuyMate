/**
 * Central price table, USD per 1M tokens. `null` = not verified: cost is then
 * recorded as NULL instead of guessed. Fill in only from Google's official
 * pricing page and record the date you checked it.
 */
export interface ModelPrice {
  inputPerMTokUsd: number | null;
  outputPerMTokUsd: number | null;
  verifiedOn: string | null;
}

export const MODEL_PRICES: Record<string, ModelPrice> = {
  'gemini-3.5-flash-lite': { inputPerMTokUsd: null, outputPerMTokUsd: null, verifiedOn: null },
  'gemini-3.8-flash-lite-tts': { inputPerMTokUsd: null, outputPerMTokUsd: null, verifiedOn: null },
};

/** Estimated cost in micro-USD, or null when the price is unknown. */
export function estimateCostMicroUsd(
  model: string,
  inputTokens?: number,
  outputTokens?: number,
): number | null {
  const price = MODEL_PRICES[model];
  if (!price || price.inputPerMTokUsd === null || price.outputPerMTokUsd === null) return null;
  if (inputTokens === undefined || outputTokens === undefined) return null;
  // tokens * USD/1M tokens = micro-USD exactly; round once at the end.
  return Math.round(inputTokens * price.inputPerMTokUsd + outputTokens * price.outputPerMTokUsd);
}
