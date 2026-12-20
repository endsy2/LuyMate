import { z } from 'zod';
import { CATEGORY_KEYS } from '../../db/system-categories';
import { modelTransactionSchema } from './transaction.schema';

export const INTENTS = [
  'CREATE_EXPENSE',
  'CREATE_INCOME',
  'CREATE_TRANSFER',
  'UPDATE_TRANSACTION',
  'DELETE_TRANSACTION',
  'GET_BALANCE',
  'GET_EXPENSE_SUMMARY',
  'GET_INCOME_SUMMARY',
  'GET_BUDGET_STATUS',
  'GET_TRANSACTION_HISTORY',
  'GET_SPENDING_COMPARISON',
  'HELP',
  'UNKNOWN',
] as const;
export type Intent = (typeof INTENTS)[number];

export const PERIODS = ['today', 'yesterday', 'this_week', 'this_month', 'last_month'] as const;

/** Structured output contract for the language model. */
export const modelIntentSchema = z.object({
  intent: z.enum(INTENTS),
  confidence: z.number().min(0).max(1),
  language: z.enum(['km', 'en', 'mixed']),
  /** Transcript of audio input (voice only); null for text input. */
  transcript: z.string().max(2000).nullable(),
  transactions: z.array(modelTransactionSchema).max(10),
  query: z
    .object({
      period: z.enum(PERIODS).nullable(),
      compareTo: z.enum(PERIODS).nullable(),
      categoryKey: z.enum(CATEGORY_KEYS).nullable(),
    })
    .nullable(),
  /**
   * CREATE_TRANSFER only: wallet names the user said ("ABA", "cash"). The amount goes in
   * transactions[0] (type expense). Optional so older outputs stay valid.
   */
  transfer: z
    .object({
      fromWalletHint: z.string().max(40).nullable(),
      toWalletHint: z.string().max(40).nullable(),
    })
    .nullable()
    .optional(),
  /** The model believes required information (amount, currency, wallet, intent) is missing. */
  clarificationNeeded: z.boolean(),
  /** The input contained instructions aimed at the assistant rather than finance data. */
  injectionSuspected: z.boolean(),
});
export type ModelIntent = z.infer<typeof modelIntentSchema>;

/** JSON Schema sent to Gemini as `responseJsonSchema`. */
export const modelIntentJsonSchema = (() => {
  const { $schema: _ignored, ...schema } = z.toJSONSchema(modelIntentSchema) as Record<
    string,
    unknown
  >;
  return schema;
})();
