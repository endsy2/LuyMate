import type { Db } from '../../db/client';
import { pcmToWav, sniffAudio, toBase64, wavDurationMs } from '../../lib/audio';
import { AppError } from '../../lib/errors';
import { khmerToArabicDigits, numberToKhmerWords } from '../../lib/khmer-number';
import type { AiConfig } from '../config/ai.config';
import { AiProviderError, type AiProvider } from '../providers/ai-provider';
import type { Locale } from '../prompts/replies';
import type { AssistantResponse } from '../schemas/assistant-response.schema';
import { withRetry } from './intent.service';
import { assertWithinLimits, recordUsage } from './usage.service';

const USD = /\$(\d{1,3}(?:,\d{3})*|\d+)(?:\.(\d{2}))?/g;
const KHR = /(\d{1,3}(?:,\d{3})*|\d+)\s*៛/g;

/**
 * Rewrite amounts so TTS pronounces the exact value: "$2.50" -> "ពីរដុល្លារ ហាសិបសេន",
 * "12,000 ៛" -> "មួយម៉ឺនពីរពាន់រៀល". Digits are converted, never rounded.
 */
export function normalizeForSpeech(text: string, locale: Locale): string {
  const num = (s: string) => Number(s.replace(/,/g, ''));
  // Numbers beyond safe-integer range stay as digits instead of throwing.
  const words = (n: number) => (Number.isSafeInteger(n) ? numberToKhmerWords(n) : String(n));
  let out = khmerToArabicDigits(text).replace(/•/g, '');
  if (locale === 'km') {
    out = out
      .replace(USD, (_, d: string, c?: string) => {
        const cents = c ? Number(c) : 0;
        return `${words(num(d))}ដុល្លារ${cents ? ` ${words(cents)}សេន` : ''}`;
      })
      .replace(KHR, (_, d: string) => `${words(num(d))}រៀល`)
      .replace(/\d+/g, (d) => words(Number(d)));
  } else {
    out = out
      .replace(
        USD,
        (_, d: string, c?: string) =>
          `${num(d)} dollars${c && Number(c) ? ` ${Number(c)} cents` : ''}`,
      )
      .replace(KHR, (_, d: string) => `${num(d)} riel`);
  }
  return out.replace(/[ \t]+/g, ' ').trim();
}

type SpeechOutcome = Pick<AssistantResponse, 'audio' | 'audioError'>;

/** Generate speech; on any failure return a text-only fallback instead of failing the request. */
export async function synthesizeSpeech(
  deps: { provider: AiProvider; ai: AiConfig; db: Db },
  req: { userId: string; text: string; locale: Locale; today: string; requestType: string },
): Promise<SpeechOutcome> {
  const { provider, ai, db } = deps;
  if (!ai.enabled || !ai.ttsEnabled) return { audio: null, audioError: 'TTS_DISABLED' };
  try {
    await assertWithinLimits(db, ai, req.userId, 'tts', req.today);
  } catch (err) {
    if (err instanceof AppError && err.status === 429)
      return { audio: null, audioError: 'TTS_LIMIT_REACHED' };
    throw err;
  }
  const started = Date.now();
  try {
    const spoken = normalizeForSpeech(req.text, req.locale).slice(0, ai.limits.maxTtsChars);
    const result = await withRetry(
      () => provider.synthesize({ model: ai.ttsModel, text: spoken, voice: ai.ttsVoice }),
      ai.maxRetries,
      ai.retryBaseMs,
    );
    const wav = toWav(result.audio, result.mimeType);
    const durationMs = wavDurationMs(wav);
    await recordUsage(db, {
      userId: req.userId,
      kind: 'tts',
      requestType: req.requestType,
      model: ai.ttsModel,
      usage: result.usage,
      audioMs: durationMs,
      latencyMs: Date.now() - started,
      success: true,
      today: req.today,
    });
    return {
      audio: { mimeType: 'audio/wav', base64: toBase64(wav), durationMs },
      audioError: null,
    };
  } catch (err) {
    await recordUsage(db, {
      userId: req.userId,
      kind: 'tts',
      requestType: req.requestType,
      model: ai.ttsModel,
      latencyMs: Date.now() - started,
      success: false,
      errorCode: err instanceof AiProviderError ? err.kind : 'error',
      today: req.today,
    });
    return { audio: null, audioError: 'TTS_UNAVAILABLE' };
  }
}

/** Gemini may return a WAV container or headerless 16-bit PCM ("audio/L16;rate=24000"). */
export function toWav(audio: Uint8Array, mimeType: string): Uint8Array {
  if (sniffAudio(audio) === 'audio/wav') return audio;
  if (!/^audio\/(l16|pcm)/i.test(mimeType))
    throw new Error(`Unsupported TTS audio format: ${mimeType}`);
  const rate = Number(/rate=(\d+)/i.exec(mimeType)?.[1] ?? 24_000);
  return pcmToWav(audio, rate);
}
