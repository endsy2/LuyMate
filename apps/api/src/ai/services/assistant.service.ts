import type { Db } from '../../db/client';
import { COMPARE_DEFAULT, localDate } from '../../lib/dates';
import { AppError } from '../../lib/errors';
import type { Currency } from '../../lib/money';
import { listTransactions } from '../../modules/transactions/manual-transactions.service';
import { listActiveWallets } from '../../modules/wallets/wallets.repository';
import type { AiConfig } from '../config/ai.config';
import { AiProviderError, type AiProvider, type MediaInput } from '../providers/ai-provider';
import * as replies from '../prompts/replies';
import type { AssistantResponse, ClarificationReason } from '../schemas/assistant-response.schema';
import type { ModelIntent } from '../schemas/intent.schema';
import { getBudgetStatusTool } from '../tools/get-budget-status.tool';
import { getExpensesTool } from '../tools/get-expenses.tool';
import { getBalanceTool, getSummaryTool } from '../tools/get-summary.tool';
import {
  prepareChangeTool,
  prepareTransactionTool,
  prepareTransferTool,
} from '../tools/prepare-transaction.tool';
import type { ToolContext } from '../tools/registry';
import { answerContext, pendingContext, saveContext, takeContext } from './follow-up.service';
import {
  MIN_INTENT_CONFIDENCE,
  normalizeTransactions,
  normalizeTransfer,
  normalizeUpdate,
  understand,
} from './intent.service';
import { synthesizeSpeech } from './speech.service';
import { assertWithinLimits, recordUsage } from './usage.service';

export interface AssistantDeps {
  db: Db;
  provider: AiProvider;
  ai: AiConfig;
  now: () => number;
}

export interface AssistantRequest {
  requestId: string;
  userId: string;
  kind: 'text' | 'voice' | 'receipt';
  text?: string;
  media?: MediaInput;
  audioMs?: number | null;
  locale: replies.Locale;
  voiceReply: boolean;
}

export async function handleAssistantRequest(
  deps: AssistantDeps,
  req: AssistantRequest,
): Promise<AssistantResponse> {
  const { db, ai } = deps;
  if (!ai.enabled)
    throw new AppError(
      503,
      'AI_DISABLED',
      'The assistant is turned off. Please enter it manually.',
    );
  const now = deps.now();
  const today = localDate(now);

  // LM-053: every request clears a pending clarification; a bare reply to it ("រៀល", "5000")
  // completes the earlier request from stored validated fields, without calling the model.
  const pending = await takeContext(db, req.userId, now);
  const followUp =
    pending && req.kind === 'text' && req.text ? answerContext(pending, req.text) : null;
  const intent = followUp ? followUp.intent : await callModel(deps, req, today);
  const sourceText = followUp ? followUp.sourceText : (req.text ?? intent.transcript ?? '');

  const tool: ToolContext = { db, userId: req.userId, today, now };
  const locale = req.locale;
  const base: AssistantResponse = {
    requestId: req.requestId,
    intent: intent.intent,
    status: 'answer',
    message: { text: '', locale },
    transcript: req.kind === 'voice' ? intent.transcript : null,
    draft: null,
    clarification: null,
    data: null,
    audio: null,
    audioError: null,
  };
  const clarify = (reasons: ClarificationReason[]): AssistantResponse => ({
    ...base,
    status: 'clarification',
    clarification: { reasons },
    message: { text: replies.clarificationText(reasons, locale), locale },
  });

  let response: AssistantResponse;
  const period = intent.query?.period ?? null;
  if (intent.intent === 'UNKNOWN' || intent.confidence < MIN_INTENT_CONFIDENCE) {
    response = clarify(['AMBIGUOUS_INTENT']);
  } else {
    switch (intent.intent) {
      case 'CREATE_EXPENSE':
      case 'CREATE_INCOME': {
        const wallets = await listActiveWallets(db, req.userId);
        const normalized = normalizeTransactions(intent, {
          today,
          sourceText,
          wallets,
          receipt: req.kind === 'receipt' && !followUp,
        });
        if (normalized.reasons.length > 0) {
          const ctx = pendingContext(intent, normalized.reasons, sourceText);
          if (ctx) await saveContext(db, req.userId, ctx, now);
          response = clarify(normalized.reasons);
          break;
        }
        const source = req.kind === 'text' ? 'assistant' : req.kind;
        const draft = await prepareTransactionTool(tool, {
          transactions: normalized.transactions,
          source,
        });
        response = {
          ...base,
          status: 'preview',
          draft,
          message: { text: replies.previewText(draft.transactions, locale, today), locale },
        };
        break;
      }
      case 'GET_EXPENSE_SUMMARY':
      case 'GET_INCOME_SUMMARY': {
        const p = period ?? 'this_month';
        const { current } = await getSummaryTool(tool, { period: p, compareTo: null });
        const income = intent.intent === 'GET_INCOME_SUMMARY';
        const category = intent.query?.categoryKey ?? null;
        const totals =
          category && !income
            ? categoryTotals(current.byCategory, category)
            : income
              ? current.income
              : current.expense;
        response = {
          ...base,
          data: { period: p, from: current.from, to: current.to, totals, categoryKey: category },
          message: { text: replies.expenseSummaryText(p, totals, locale, income), locale },
        };
        break;
      }
      case 'GET_SPENDING_COMPARISON': {
        const p = period ?? 'this_month';
        const compareTo = intent.query?.compareTo ?? COMPARE_DEFAULT[p];
        const { current, comparison } = await getSummaryTool(tool, { period: p, compareTo });
        const a = { period: p, totals: current.expense };
        const b = { period: compareTo, totals: comparison!.expense };
        response = {
          ...base,
          data: { current: a, comparison: b },
          message: { text: replies.comparisonText(a, b, locale), locale },
        };
        break;
      }
      case 'GET_BALANCE': {
        const { wallets } = await getBalanceTool(tool);
        response = {
          ...base,
          data: { wallets },
          message: { text: replies.balanceText(wallets, locale), locale },
        };
        break;
      }
      case 'GET_TRANSACTION_HISTORY': {
        const p = period ?? 'today';
        const history = await getExpensesTool(tool, { period: p, limit: 20 });
        response = {
          ...base,
          data: history,
          message: { text: replies.historyText(history.items.length, p, locale), locale },
        };
        break;
      }
      case 'CREATE_TRANSFER': {
        const wallets = await listActiveWallets(db, req.userId);
        const normalized = normalizeTransfer(intent, { today, sourceText, wallets });
        if ('reasons' in normalized) {
          response = clarify(normalized.reasons);
          break;
        }
        const draft = await prepareTransferTool(tool, {
          transfer: normalized.transfer,
          source: req.kind === 'text' ? 'assistant' : req.kind,
        });
        response = {
          ...base,
          status: 'preview',
          draft,
          message: {
            text: replies.transferPreviewText(normalized.transfer, locale, today),
            locale,
          },
        };
        break;
      }
      case 'GET_BUDGET_STATUS': {
        const status = await getBudgetStatusTool(tool, {
          categoryKey: intent.query?.categoryKey ?? null,
        });
        response = {
          ...base,
          data: status,
          message: {
            text: replies.budgetStatusText(status.budgets, status.categoryKey, locale),
            locale,
          },
        };
        break;
      }
      case 'HELP':
        response = { ...base, message: { text: replies.helpText(locale), locale } };
        break;
      case 'UPDATE_TRANSACTION':
      case 'DELETE_TRANSACTION': {
        // Only "my last transaction" is supported: the caller's newest non-deleted, non-transfer row.
        const {
          items: [latest],
        } = await listTransactions(db, req.userId, { limit: 1 });
        if (!latest) {
          response = { ...base, message: { text: replies.noTransactionsText(locale), locale } };
          break;
        }
        const target = {
          id: latest.id,
          type: latest.type,
          amountMinor: latest.amountMinor,
          currency: latest.currency,
          categoryKey: latest.categoryKey ?? `other_${latest.type}`,
          walletId: latest.walletId,
          localDate: latest.localDate,
          note: latest.note,
        };
        const source = req.kind === 'text' ? 'assistant' : req.kind;
        if (intent.intent === 'DELETE_TRANSACTION') {
          const draft = await prepareChangeTool(tool, {
            change: { kind: 'delete', target, version: latest.updatedAt },
            source,
          });
          response = {
            ...base,
            status: 'preview',
            draft,
            message: { text: replies.deletePreviewText(target, locale, today), locale },
          };
          break;
        }
        const change = normalizeUpdate(intent, target, { today, sourceText });
        if ('reasons' in change) {
          response = clarify(change.reasons);
          break;
        }
        const draft = await prepareChangeTool(tool, {
          change: {
            kind: 'update',
            target,
            version: latest.updatedAt,
            transaction: change.transaction,
          },
          source,
        });
        response = {
          ...base,
          status: 'preview',
          draft,
          message: {
            text: replies.updatePreviewText(target, change.transaction, locale, today),
            locale,
          },
        };
        break;
      }
      default:
        response = {
          ...base,
          status: 'unsupported',
          message: { text: replies.unsupportedText(locale), locale },
        };
    }
  }

  if (req.voiceReply) {
    const speech = await synthesizeSpeech(deps, {
      userId: req.userId,
      text: response.message.text,
      locale,
      today,
      requestType: `${req.kind}_reply`,
    });
    response = { ...response, ...speech };
  }
  return response;
}

/** One metered model call; usage is recorded for success and failure. */
async function callModel(
  deps: AssistantDeps,
  req: AssistantRequest,
  today: string,
): Promise<ModelIntent> {
  const { db, provider, ai } = deps;
  await assertWithinLimits(db, ai, req.userId, 'llm', today);
  const started = Date.now();
  const usageBase = {
    userId: req.userId,
    kind: 'llm' as const,
    requestType: req.kind,
    model: ai.model,
    today,
  };
  try {
    const outcome = await understand(provider, ai, {
      kind: req.kind,
      text: req.text,
      media: req.media,
      today,
    });
    await recordUsage(db, {
      ...usageBase,
      usage: outcome.usage,
      audioMs: req.audioMs,
      latencyMs: Date.now() - started,
      success: true,
    });
    return outcome.intent;
  } catch (err) {
    const code =
      err instanceof AiProviderError ? err.kind : err instanceof AppError ? err.code : 'error';
    await recordUsage(db, {
      ...usageBase,
      audioMs: req.audioMs,
      latencyMs: Date.now() - started,
      success: false,
      errorCode: code,
    });
    if (err instanceof AiProviderError) {
      throw err.kind === 'rate_limited'
        ? new AppError(503, 'AI_RATE_LIMITED', 'The assistant is busy. Please try again shortly.')
        : new AppError(
            503,
            'AI_UNAVAILABLE',
            'The assistant is unavailable. Please enter it manually.',
          );
    }
    throw err;
  }
}

function categoryTotals(
  rows: Array<{ categoryKey: string; currency: Currency; totalMinor: number }>,
  key: string,
) {
  const totals: Record<Currency, number> = { USD: 0, KHR: 0 };
  for (const r of rows) if (r.categoryKey === key) totals[r.currency] += r.totalMinor;
  return totals;
}
