import { createRoute, OpenAPIHono, z } from '@hono/zod-openapi';
import { bodyLimit } from 'hono/body-limit';
import { createMiddleware } from 'hono/factory';
import { aiConfigFrom } from '../../ai/config/ai.config';
import type { AiProvider } from '../../ai/providers/ai-provider';
import {
  assistantResponseSchema,
  audioPayloadSchema,
  type AssistantResponse,
} from '../../ai/schemas/assistant-response.schema';
import { handleAssistantRequest, type AssistantDeps } from '../../ai/services/assistant.service';
import { confirmationText, previewText } from '../../ai/prompts/replies';
import { draftTransactionSchema } from '../../ai/schemas/transaction.schema';
import { receiptMedia } from '../../ai/services/receipt.service';
import { synthesizeSpeech } from '../../ai/services/speech.service';
import { createDb } from '../../db/client';
import type { AppEnv, Config } from '../../env';
import {
  AUDIO_MIME_TYPES,
  minDurationMs,
  sniffAudio,
  toBase64,
  wavDurationMs,
} from '../../lib/audio';
import { requireAuth } from '../../lib/auth';
import { localDate } from '../../lib/dates';
import { AppError } from '../../lib/errors';
import { isIsoDate } from '../../lib/dates';
import { storeReceipt } from '../receipts/receipts.service';
import { confirmDraft, editDraft } from './drafts.service';

export interface AssistantRouteOptions {
  provider: (cfg: Config) => AiProvider;
  now: () => number;
}

const locale = z.enum(['km', 'en']).default('km');
const formBool = z
  .enum(['true', 'false'])
  .default('false')
  .transform((v) => v === 'true');
const file = z
  .custom<File>((v) => v instanceof File, 'Expected a file')
  .openapi({ type: 'string', format: 'binary' });
const errorSchema = z.object({ error: z.object({ code: z.string(), message: z.string() }) });
const security = [{ bearerAuth: [] }];
const errors = {
  400: { content: { 'application/json': { schema: errorSchema } }, description: 'Invalid request' },
  401: {
    content: { 'application/json': { schema: errorSchema } },
    description: 'Not authenticated',
  },
  429: {
    content: { 'application/json': { schema: errorSchema } },
    description: 'Usage limit reached',
  },
  503: {
    content: { 'application/json': { schema: errorSchema } },
    description: 'AI disabled or unavailable',
  },
};
const ok = (schema: z.ZodType, description: string) => ({
  200: { content: { 'application/json': { schema } }, description },
});

const chatRoute = createRoute({
  method: 'post',
  path: '/chat',
  tags: ['assistant'],
  security,
  summary: 'Understand a Khmer/English text request',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({
            message: z.string().trim().min(1).max(10_000),
            locale,
            voiceReply: z.boolean().default(false),
          }),
        },
      },
    },
  },
  responses: { ...ok(assistantResponseSchema, 'Preview, clarification or answer'), ...errors },
});

const voiceRoute = createRoute({
  method: 'post',
  path: '/voice',
  tags: ['assistant'],
  security,
  summary: 'Understand a recorded voice request (WAV/M4A/AAC/OGG/MP3/FLAC)',
  request: {
    body: {
      required: true,
      content: {
        'multipart/form-data': {
          schema: z.object({
            audio: file,
            durationMs: z.coerce.number().int().positive(),
            locale,
            voiceReply: formBool,
          }),
        },
      },
    },
  },
  responses: { ...ok(assistantResponseSchema, 'Preview, clarification or answer'), ...errors },
});

const ttsRoute = createRoute({
  method: 'post',
  path: '/tts',
  tags: ['assistant'],
  security,
  summary: 'Speak a short text (Khmer or English) as WAV',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({ text: z.string().trim().min(1).max(5_000), locale }),
        },
      },
    },
  },
  responses: {
    ...ok(
      z.object({
        text: z.string(),
        audio: audioPayloadSchema.nullable(),
        audioError: z.string().nullable(),
      }),
      'Audio, or audio=null with audioError when speech is unavailable (text fallback)',
    ),
    ...errors,
  },
});

const confirmRoute = createRoute({
  method: 'post',
  path: '/confirm',
  tags: ['assistant'],
  security,
  summary: 'Confirm a draft and save its transactions (idempotent)',
  request: {
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({
            draftId: z.string().min(1).max(64),
            locale,
            /** true: also return spoken audio of the confirmation (counts against the TTS limit). */
            voiceReply: z.boolean().default(false),
          }),
        },
      },
    },
  },
  responses: {
    ...ok(
      z.object({
        draftId: z.string(),
        replayed: z.boolean(),
        transactionIds: z.array(z.string()),
        message: assistantResponseSchema.shape.message,
        audio: assistantResponseSchema.shape.audio,
        audioError: assistantResponseSchema.shape.audioError,
      }),
      'Saved (or already saved)',
    ),
    ...errors,
    404: {
      content: { 'application/json': { schema: errorSchema } },
      description: 'Draft not found for this user',
    },
    410: { content: { 'application/json': { schema: errorSchema } }, description: 'Draft expired' },
  },
});

const draftItemsSchema = z
  .array(
    draftTransactionSchema
      .omit({ amountSource: true })
      .extend({ localDate: z.string().refine(isIsoDate, 'Expected YYYY-MM-DD') }),
  )
  .min(1)
  .max(10);

const editDraftRoute = createRoute({
  method: 'patch',
  path: '/drafts/{id}',
  tags: ['assistant'],
  security,
  summary: 'Replace the items of a pending draft before confirming (nothing is saved)',
  request: {
    params: z.object({ id: z.string().min(1).max(64) }),
    body: {
      required: true,
      content: {
        'application/json': {
          schema: z.object({
            /** Full replacement of the item list; amountSource is set by the server. */
            transactions: draftItemsSchema,
            locale,
          }),
        },
      },
    },
  },
  responses: {
    ...ok(
      z.object({
        id: z.string(),
        expiresAt: z.int(),
        transactions: z.array(draftTransactionSchema),
        message: assistantResponseSchema.shape.message,
      }),
      'Updated draft with a fresh preview message',
    ),
    400: errors[400],
    401: errors[401],
    404: {
      content: { 'application/json': { schema: errorSchema } },
      description: 'Draft or wallet not found for this user',
    },
    409: {
      content: { 'application/json': { schema: errorSchema } },
      description:
        'Draft already confirmed or not a transactions draft, or currency does not match the wallet',
    },
    410: { content: { 'application/json': { schema: errorSchema } }, description: 'Draft expired' },
  },
});

const receiptRoute = createRoute({
  method: 'post',
  path: '/receipt',
  tags: ['assistant'],
  security,
  summary:
    'Extract an expense draft from a receipt image; the image is stored only when store=true (consent)',
  request: {
    body: {
      required: true,
      content: {
        'multipart/form-data': {
          schema: z.object({
            image: file,
            locale,
            voiceReply: formBool,
            /** Explicit consent to keep the image in storage for RECEIPT_RETENTION_DAYS. Default false. */
            store: formBool,
          }),
        },
      },
    },
  },
  responses: { ...ok(assistantResponseSchema, 'Preview or clarification'), ...errors },
});

const limitBody = (pick: (cfg: Config) => number) =>
  createMiddleware<AppEnv>((c, next) =>
    bodyLimit({
      maxSize: pick(c.var.config) + 64 * 1024, // multipart overhead
      onError: () => {
        throw new AppError(413, 'PAYLOAD_TOO_LARGE', 'Upload is too large');
      },
    })(c, next),
  );

export function assistantRoutes(opts: AssistantRouteOptions) {
  const app = new OpenAPIHono<AppEnv>({
    defaultHook: (result) => {
      if (!result.success) {
        const fields = [
          ...new Set(result.error.issues.map((i) => i.path.join('.') || '(body)')),
        ].join(', ');
        throw new AppError(400, 'VALIDATION_ERROR', `Invalid fields: ${fields}`);
      }
    },
  });
  app.use('*', requireAuth);
  app.use(
    '/voice',
    limitBody((cfg) => cfg.AI_MAX_AUDIO_BYTES),
  );
  app.use(
    '/receipt',
    limitBody((cfg) => cfg.AI_MAX_IMAGE_BYTES),
  );

  const deps = (c: { env: AppEnv['Bindings']; var: AppEnv['Variables'] }): AssistantDeps => ({
    db: createDb(c.env.DB),
    provider: opts.provider(c.var.config),
    ai: aiConfigFrom(c.var.config),
    now: opts.now,
  });

  return app
    .openapi(chatRoute, async (c) => {
      const body = c.req.valid('json');
      const d = deps(c);
      if (body.message.length > d.ai.limits.maxTextChars)
        throw new AppError(413, 'TEXT_TOO_LONG', 'Message is too long');
      const res = await handleAssistantRequest(d, {
        requestId: c.var.requestId,
        userId: c.var.userId,
        kind: 'text',
        text: body.message,
        locale: body.locale,
        voiceReply: body.voiceReply,
      });
      return c.json(res, 200);
    })
    .openapi(voiceRoute, async (c) => {
      const form = c.req.valid('form');
      const d = deps(c);
      const bytes = new Uint8Array(await form.audio.arrayBuffer());
      if (bytes.length > d.ai.limits.maxAudioBytes)
        throw new AppError(413, 'AUDIO_TOO_LARGE', 'Recording is too large');
      const mimeType = sniffAudio(bytes);
      if (!mimeType) {
        throw new AppError(
          415,
          'UNSUPPORTED_AUDIO',
          `Audio must be one of: ${AUDIO_MIME_TYPES.join(', ')}`,
        );
      }
      // WAV: exact from the header. Others: never shorter than the size allows at the format's top bitrate.
      const durationMs =
        wavDurationMs(bytes) ?? Math.max(form.durationMs, minDurationMs(bytes.length, mimeType));
      if (durationMs > d.ai.limits.maxAudioSeconds * 1000) {
        throw new AppError(
          413,
          'AUDIO_TOO_LONG',
          `Recording must be at most ${d.ai.limits.maxAudioSeconds} seconds`,
        );
      }
      const res = await handleAssistantRequest(d, {
        requestId: c.var.requestId,
        userId: c.var.userId,
        kind: 'voice',
        media: { mimeType, base64: toBase64(bytes) },
        audioMs: durationMs,
        locale: form.locale,
        voiceReply: form.voiceReply,
      });
      return c.json(res, 200);
    })
    .openapi(ttsRoute, async (c) => {
      const body = c.req.valid('json');
      const d = deps(c);
      if (!d.ai.enabled) throw new AppError(503, 'AI_DISABLED', 'The assistant is turned off');
      if (body.text.length > d.ai.limits.maxTtsChars)
        throw new AppError(413, 'TEXT_TOO_LONG', 'Text is too long');
      const speech = await synthesizeSpeech(d, {
        userId: c.var.userId,
        text: body.text,
        locale: body.locale,
        today: localDate(d.now()),
        requestType: 'tts',
      });
      return c.json({ text: body.text, ...speech }, 200);
    })
    .openapi(confirmRoute, async (c) => {
      const body = c.req.valid('json');
      const d = deps(c);
      const now = d.now();
      const { summary, ...saved } = await confirmDraft(d.db, c.var.userId, body.draftId, now);
      const text = confirmationText(summary, saved.transactionIds.length, body.locale);
      // TTS only when asked; a replayed confirm re-synthesizes only if the client asks again.
      let speech: Pick<AssistantResponse, 'audio' | 'audioError'> = {
        audio: null,
        audioError: null,
      };
      if (body.voiceReply) {
        try {
          speech = await synthesizeSpeech(d, {
            userId: c.var.userId,
            text,
            locale: body.locale,
            today: localDate(now),
            requestType: 'confirm_reply',
          });
        } catch {
          // The save is already committed: never report it as failed because speech bookkeeping failed.
          speech = { audio: null, audioError: 'TTS_UNAVAILABLE' };
        }
      }
      return c.json({ ...saved, message: { text, locale: body.locale }, ...speech }, 200);
    })
    .openapi(editDraftRoute, async (c) => {
      const body = c.req.valid('json');
      const now = opts.now();
      const draft = await editDraft(
        createDb(c.env.DB),
        c.var.userId,
        c.req.valid('param').id,
        body.transactions,
        now,
      );
      const text = previewText(draft.transactions, body.locale, localDate(now));
      return c.json({ ...draft, message: { text, locale: body.locale } }, 200);
    })
    .openapi(receiptRoute, async (c) => {
      const form = c.req.valid('form');
      const d = deps(c);
      const bytes = new Uint8Array(await form.image.arrayBuffer());
      const media = receiptMedia(bytes, d.ai.limits.maxImageBytes, toBase64);
      const res = await handleAssistantRequest(d, {
        requestId: c.var.requestId,
        userId: c.var.userId,
        kind: 'receipt',
        media,
        locale: form.locale,
        voiceReply: form.voiceReply,
      });
      if (!form.store) return c.json(res, 200);
      // Stored only after the user explicitly opted in, and only once extraction succeeded.
      const receipt = await storeReceipt(
        d.db,
        c.env.RECEIPTS,
        {
          userId: c.var.userId,
          bytes,
          mime: media.mimeType as 'image/jpeg' | 'image/png' | 'image/webp',
          draftId: res.draft?.id ?? null,
          retentionDays: c.var.config.RECEIPT_RETENTION_DAYS,
        },
        d.now(),
      );
      return c.json({ ...res, receiptId: receipt.id }, 200);
    });
}
