import { and, count, eq, sql } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { aiUsage, users } from '../../db/schema';
import { AppError } from '../../lib/errors';
import type { AiConfig } from '../config/ai.config';
import { estimateCostMicroUsd } from '../config/pricing';
import type { Usage } from '../providers/ai-provider';

export type UsageKind = 'llm' | 'tts';

/**
 * Per-user and app-wide daily limits, counted from ai_usage in D1.
 * ponytail: count-then-call is not atomic, so concurrent requests can overshoot a limit by a few;
 * move to a Durable Object counter if exact enforcement matters.
 */
export async function assertWithinLimits(
  db: Db,
  ai: AiConfig,
  userId: string,
  kind: UsageKind,
  today: string,
) {
  const userLimit = kind === 'llm' ? ai.limits.userDailyLlm : ai.limits.userDailyTts;
  const appLimit = kind === 'llm' ? ai.limits.appDailyLlm : ai.limits.appDailyTts;
  const [[user], [app]] = await Promise.all([
    db
      .select({ n: count() })
      .from(aiUsage)
      .where(and(eq(aiUsage.userId, userId), eq(aiUsage.localDate, today), eq(aiUsage.kind, kind))),
    db
      .select({ n: count() })
      .from(aiUsage)
      .where(and(eq(aiUsage.localDate, today), eq(aiUsage.kind, kind))),
  ]);
  if ((app?.n ?? 0) >= appLimit) {
    throw new AppError(
      429,
      'AI_QUOTA_EXHAUSTED',
      'The assistant has reached its daily limit. Please enter it manually.',
    );
  }
  if ((user?.n ?? 0) >= userLimit) {
    throw new AppError(
      429,
      'AI_USER_LIMIT_REACHED',
      'You have reached your daily assistant limit.',
    );
  }
}

/** Records metadata only: never prompts, transcripts, audio or amounts. */
export async function recordUsage(
  db: Db,
  entry: {
    userId: string;
    kind: UsageKind;
    requestType: string;
    model: string;
    usage?: Usage;
    audioMs?: number | null;
    latencyMs: number;
    success: boolean;
    errorCode?: string | null;
    today: string;
  },
) {
  const row = {
    userId: entry.userId,
    kind: entry.kind,
    requestType: entry.requestType,
    model: entry.model,
    inputTokens: entry.usage?.inputTokens ?? null,
    outputTokens: entry.usage?.outputTokens ?? null,
    audioMs: entry.audioMs ?? null,
    latencyMs: entry.latencyMs,
    success: entry.success,
    errorCode: entry.errorCode ?? null,
    estCostMicroUsd: estimateCostMicroUsd(
      entry.model,
      entry.usage?.inputTokens,
      entry.usage?.outputTokens,
    ),
    localDate: entry.today,
  };
  await db.insert(aiUsage).values({
    ...row,
    // The account may have been deleted while the model was answering: keep the row anonymous.
    userId: sql`case when exists (select 1 from ${users} where ${users.id} = ${entry.userId}) then ${entry.userId} else 'deleted' end`,
  });
  console.log(JSON.stringify({ event: 'ai_usage', ...row, userId: undefined }));
}
