import type { Config } from '../../env';
import type { AiProvider } from '../providers/ai-provider';
import { GeminiProvider } from '../providers/gemini.provider';
import { MockProvider } from '../providers/mock.provider';

export interface AiConfig {
  enabled: boolean;
  provider: 'mock' | 'gemini';
  model: string;
  ttsModel: string;
  ttsEnabled: boolean;
  ttsVoice: string;
  maxOutputTokens: number;
  timeoutMs: number;
  maxRetries: number;
  retryBaseMs: number;
  limits: {
    userDailyLlm: number;
    userDailyTts: number;
    appDailyLlm: number;
    appDailyTts: number;
    maxAudioSeconds: number;
    maxAudioBytes: number;
    maxImageBytes: number;
    maxTextChars: number;
    maxTtsChars: number;
  };
}

/** Model IDs come only from configuration; nothing substitutes another (paid) model. */
export function aiConfigFrom(cfg: Config): AiConfig {
  return {
    enabled: cfg.AI_ENABLED,
    provider: cfg.AI_PROVIDER,
    model: cfg.GEMINI_MODEL,
    ttsModel: cfg.GEMINI_TTS_MODEL,
    ttsEnabled: cfg.TTS_ENABLED,
    ttsVoice: cfg.TTS_VOICE,
    maxOutputTokens: cfg.AI_MAX_OUTPUT_TOKENS,
    timeoutMs: cfg.AI_TIMEOUT_MS,
    maxRetries: cfg.AI_MAX_RETRIES,
    retryBaseMs: cfg.AI_RETRY_BASE_MS,
    limits: {
      userDailyLlm: cfg.AI_USER_DAILY_LIMIT,
      userDailyTts: cfg.TTS_USER_DAILY_LIMIT,
      appDailyLlm: cfg.AI_APP_DAILY_LIMIT,
      appDailyTts: cfg.TTS_APP_DAILY_LIMIT,
      maxAudioSeconds: cfg.AI_MAX_AUDIO_SECONDS,
      maxAudioBytes: cfg.AI_MAX_AUDIO_BYTES,
      maxImageBytes: cfg.AI_MAX_IMAGE_BYTES,
      maxTextChars: cfg.AI_MAX_TEXT_CHARS,
      maxTtsChars: cfg.TTS_MAX_TEXT_CHARS,
    },
  };
}

export function createAiProvider(cfg: Config): AiProvider {
  if (cfg.AI_PROVIDER === 'gemini')
    return new GeminiProvider(cfg.GEMINI_API_KEY!, cfg.AI_TIMEOUT_MS);
  return new MockProvider();
}
