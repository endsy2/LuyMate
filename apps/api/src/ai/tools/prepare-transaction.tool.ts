import { assistantDrafts } from '../../db/schema';
import { newId } from '../../lib/ids';
import type { AssistantResponse } from '../schemas/assistant-response.schema';
import type { DraftTransaction, DraftTransfer } from '../schemas/transaction.schema';
import type { ToolContext } from './registry';

export const DRAFT_TTL_MS = 15 * 60 * 1000;

type Source = 'assistant' | 'voice' | 'receipt';
export type DraftTarget = NonNullable<NonNullable<AssistantResponse['draft']>['target']>;

/** Stored payload per draft kind. Validated, backend-normalized values only; never raw model output. */
export type DraftPayload =
  | { kind: 'transactions'; transactions: DraftTransaction[] }
  | { kind: 'transfer'; transfer: DraftTransfer }
  | {
      kind: 'update';
      target: DraftTarget;
      /** `updated_at` of the target when previewed: confirm fails with 409 if it changed. */
      version: number | null;
      transaction: DraftTransaction;
    }
  | { kind: 'delete'; target: DraftTarget; version: number | null };

/** Transactions drafts keep their original array format for backwards compatibility. */
export const serializePayload = (p: DraftPayload) =>
  JSON.stringify(p.kind === 'transactions' ? p.transactions : p);

/**
 * Stores a pending draft. Nothing changes in `transactions`/`transfers` until the user explicitly
 * confirms via POST /api/v1/assistant/confirm.
 */
async function storeDraft(
  ctx: ToolContext,
  payload: DraftPayload,
  source: Source,
): Promise<NonNullable<AssistantResponse['draft']>> {
  const id = newId('drf');
  const expiresAt = ctx.now + DRAFT_TTL_MS;
  await ctx.db.insert(assistantDrafts).values({
    id,
    userId: ctx.userId,
    kind: payload.kind,
    payload: serializePayload(payload),
    source,
    expiresAt,
  });
  return {
    id,
    expiresAt,
    kind: payload.kind,
    transactions:
      payload.kind === 'transactions'
        ? payload.transactions
        : payload.kind === 'update'
          ? [payload.transaction]
          : [],
    transfer: payload.kind === 'transfer' ? payload.transfer : null,
    target: payload.kind === 'update' || payload.kind === 'delete' ? payload.target : null,
  };
}

export const prepareTransactionTool = (
  ctx: ToolContext,
  params: { transactions: DraftTransaction[]; source: Source },
) => storeDraft(ctx, { kind: 'transactions', transactions: params.transactions }, params.source);

export const prepareTransferTool = (
  ctx: ToolContext,
  params: { transfer: DraftTransfer; source: Source },
) => storeDraft(ctx, { kind: 'transfer', transfer: params.transfer }, params.source);

export const prepareChangeTool = (
  ctx: ToolContext,
  params: {
    change: Extract<DraftPayload, { kind: 'update' }> | Extract<DraftPayload, { kind: 'delete' }>;
    source: Source;
  },
) => storeDraft(ctx, params.change, params.source);
