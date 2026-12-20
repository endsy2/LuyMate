import { z } from 'zod';
import { CATEGORY_KEYS } from '../../db/system-categories';
import { CURRENCIES } from '../../lib/money';

/** One transaction as extracted by the model. Untrusted until normalized. */
export const modelTransactionSchema = z.object({
  type: z.enum(['expense', 'income']),
  /** Verbatim money span from the user's words, e.g. "១២០០០ រៀល" or "$2". */
  amountText: z.string().max(64).nullable(),
  /** Model's reading of the amount as a plain decimal string. Cross-checked, never trusted alone. */
  amount: z
    .string()
    .regex(/^\d+(\.\d+)?$/)
    .max(20)
    .nullable(),
  currency: z.enum(CURRENCIES).nullable(),
  categoryKey: z.enum(CATEGORY_KEYS).nullable(),
  description: z.string().max(80).nullable(),
  /** Relative day offset (0 = today, -1 = yesterday) or an absolute ISO date. */
  dayOffset: z.int().min(-366).max(0).nullable(),
  isoDate: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/)
    .nullable(),
  walletHint: z.string().max(40).nullable(),
});
export type ModelTransaction = z.infer<typeof modelTransactionSchema>;

/** A validated, backend-normalized transaction awaiting user confirmation. */
export const draftTransactionSchema = z.object({
  type: z.enum(['expense', 'income']),
  amountMinor: z.int().positive(),
  currency: z.enum(CURRENCIES),
  /** System key from the model, or (after a user edit) one of the user's custom keys; resolved per user on confirm. */
  categoryKey: z.string().regex(/^[a-z0-9_]{1,40}$/),
  walletId: z.string().min(1),
  localDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  note: z.string().max(80).nullable(),
  /**
   * "text" = amount re-derived by the backend parser; "model" = parser could not read it;
   * "user" = changed by the user in PATCH /assistant/drafts/:id.
   */
  amountSource: z.enum(['text', 'model', 'user']),
});
export type DraftTransaction = z.infer<typeof draftTransactionSchema>;

/** A validated transfer between two of the user's wallets awaiting confirmation (LM-033). */
export const draftTransferSchema = z.object({
  fromWalletId: z.string().min(1),
  toWalletId: z.string().min(1),
  fromWalletName: z.string(),
  toWalletName: z.string(),
  amountMinor: z.int().positive(),
  currency: z.enum(CURRENCIES),
  localDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  note: z.string().max(80).nullable(),
});
export type DraftTransfer = z.infer<typeof draftTransferSchema>;
