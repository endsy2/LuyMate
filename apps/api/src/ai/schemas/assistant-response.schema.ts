import { z } from 'zod';
import { INTENTS } from './intent.schema';
import { draftTransactionSchema, draftTransferSchema } from './transaction.schema';

export const CLARIFICATION_REASONS = [
  'AMBIGUOUS_INTENT',
  'MISSING_AMOUNT',
  'AMBIGUOUS_AMOUNT',
  'MISSING_CURRENCY',
  'MISSING_WALLET',
  'INVALID_DATE',
  'NO_TRANSACTIONS',
  /** Transfer between wallets of different currencies (no conversion), or a currency change on edit. */
  'CURRENCY_MISMATCH',
] as const;
export type ClarificationReason = (typeof CLARIFICATION_REASONS)[number];

export const audioPayloadSchema = z.object({
  mimeType: z.literal('audio/wav'),
  base64: z.string(),
  durationMs: z.int().nullable(),
});

export const assistantResponseSchema = z.object({
  requestId: z.string(),
  intent: z.enum(INTENTS),
  /**
   * preview: draft awaiting POST /confirm. clarification: ask the user. answer: read-only result.
   * unsupported: intent recognized but the feature is not built yet.
   */
  status: z.enum(['preview', 'clarification', 'answer', 'unsupported']),
  message: z.object({ text: z.string(), locale: z.enum(['km', 'en']) }),
  transcript: z.string().nullable(),
  /**
   * kind "transactions": `transactions` are created on confirm. "transfer": `transfer` is created.
   * "update": `target` is changed to `transactions[0]`. "delete": `target` is deleted.
   */
  draft: z
    .object({
      id: z.string(),
      expiresAt: z.int(),
      kind: z.enum(['transactions', 'transfer', 'update', 'delete']),
      transactions: z.array(draftTransactionSchema),
      transfer: draftTransferSchema.nullable(),
      target: draftTransactionSchema
        .omit({ amountSource: true })
        .extend({ id: z.string(), note: z.string().max(200).nullable() })
        .nullable(),
    })
    .nullable(),
  clarification: z.object({ reasons: z.array(z.enum(CLARIFICATION_REASONS)) }).nullable(),
  data: z.record(z.string(), z.unknown()).nullable(),
  audio: audioPayloadSchema.nullable(),
  audioError: z.enum(['TTS_DISABLED', 'TTS_UNAVAILABLE', 'TTS_LIMIT_REACHED']).nullable(),
  /** /assistant/receipt with store=true only: id of the stored image (GET /api/v1/receipts/:id). */
  receiptId: z.string().nullable().optional(),
});
export type AssistantResponse = z.infer<typeof assistantResponseSchema>;
