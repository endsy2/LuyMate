import { z } from 'zod';

/** Bindings declared in wrangler.jsonc plus secrets from .dev.vars / wrangler secret. */
export interface Bindings {
  DB: D1Database;
  RECEIPTS: R2Bucket;
  [key: string]: unknown;
}

const bool = z.enum(['true', 'false']).transform((v) => v === 'true');
const int = (min: number, max: number) => z.coerce.number().int().min(min).max(max);

/** Validated configuration. Invalid config fails fast with a 500 CONFIG_INVALID. */
export const configSchema = z
  .object({
    APP_ENV: z.enum(['development', 'test', 'staging', 'production']),
    JWT_SECRET: z.string().min(32, 'JWT_SECRET must be at least 32 characters'),

    AI_ENABLED: bool.default(true),
    AI_PROVIDER: z.enum(['mock', 'gemini']).default('mock'),
    GEMINI_API_KEY: z.string().min(1).optional(),
    GEMINI_MODEL: z.string().min(1).default('gemini-3.5-flash-lite'),
    GEMINI_TTS_MODEL: z.string().min(1).default('gemini-3.8-flash-lite-tts'),
    TTS_ENABLED: bool.default(true),
    TTS_VOICE: z.string().min(1).default('Kore'),

    AI_USER_DAILY_LIMIT: int(0, 10_000).default(50),
    TTS_USER_DAILY_LIMIT: int(0, 10_000).default(30),
    AI_APP_DAILY_LIMIT: int(0, 1_000_000).default(1_000),
    TTS_APP_DAILY_LIMIT: int(0, 1_000_000).default(500),
    AI_MAX_AUDIO_SECONDS: int(1, 300).default(60),
    AI_MAX_AUDIO_BYTES: int(1_024, 20_000_000).default(4_000_000),
    AI_MAX_IMAGE_BYTES: int(1_024, 20_000_000).default(5_000_000),
    AI_MAX_TEXT_CHARS: int(1, 10_000).default(1_000),
    TTS_MAX_TEXT_CHARS: int(1, 5_000).default(500),
    AI_MAX_OUTPUT_TOKENS: int(64, 65_536).default(1_024),
    AI_TIMEOUT_MS: int(1_000, 120_000).default(20_000),
    AI_MAX_RETRIES: int(0, 5).default(2),
    AI_RETRY_BASE_MS: int(0, 10_000).default(300),

    /** Days a consented receipt image is kept in R2 before the scheduled purge (LM-111). */
    RECEIPT_RETENTION_DAYS: int(1, 365).default(90),

    AUTH_REGISTER_PER_IP_HOUR: int(1, 10_000).default(20),
    /** Requests per minute per user (or per IP when unauthenticated) on /api/v1/* (LM-131). */
    RATE_LIMIT_PER_MINUTE: int(1, 100_000).default(60),
    /**
     * Comma-separated browser origins allowed by CORS, e.g. "http://localhost:5173". Empty (default):
     * no CORS headers at all. The mobile app does not need CORS.
     */
    CORS_ALLOWED_ORIGINS: z
      .string()
      .default('')
      .transform((v) =>
        v
          .split(',')
          .map((o) => o.trim())
          .filter(Boolean),
      )
      .pipe(z.array(z.url())),
    AUTH_TOKENS_PER_DEVICE_HOUR: int(1, 10_000).default(30),
  })
  .superRefine((cfg, ctx) => {
    if (cfg.AI_ENABLED && cfg.AI_PROVIDER === 'gemini' && !cfg.GEMINI_API_KEY) {
      ctx.addIssue({
        code: 'custom',
        path: ['GEMINI_API_KEY'],
        message: 'Required when AI_PROVIDER=gemini',
      });
    }
    if (cfg.APP_ENV === 'production' && cfg.AI_PROVIDER === 'mock') {
      ctx.addIssue({
        code: 'custom',
        path: ['AI_PROVIDER'],
        message: 'mock provider is not allowed in production',
      });
    }
  });

export type Config = z.infer<typeof configSchema>;

const cache = new WeakMap<object, Config>();

export function loadConfig(env: Record<string, unknown>): Config {
  const cached = cache.get(env);
  if (cached) return cached;
  const result = configSchema.safeParse(env);
  if (!result.success) {
    // Report only the invalid keys, never the values (they may be secrets).
    const keys = [...new Set(result.error.issues.map((i) => i.path.join('.')))].join(', ');
    throw new Error(`Invalid configuration: ${keys}`);
  }
  cache.set(env, result.data);
  return result.data;
}

export type AppEnv = {
  Bindings: Bindings;
  Variables: { config: Config; userId: string; requestId: string };
};
