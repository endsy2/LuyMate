import { ApiError, GoogleGenAI, Modality } from '@google/genai';
import { fromBase64 } from '../../lib/audio';
import {
  AiProviderError,
  type AiProvider,
  type SynthesizeRequest,
  type SynthesizeResult,
  type UnderstandRequest,
  type UnderstandResult,
} from './ai-provider';

/** Google Gen AI SDK adapter. Never used in automated tests. */
export class GeminiProvider implements AiProvider {
  readonly name = 'gemini';
  private readonly client: GoogleGenAI;

  constructor(apiKey: string, timeoutMs: number) {
    // TTS requires the v1beta API surface per Gemini speech-generation docs.
    this.client = new GoogleGenAI({
      apiKey,
      httpOptions: { timeout: timeoutMs, apiVersion: 'v1beta' },
    });
  }

  async understand(req: UnderstandRequest): Promise<UnderstandResult> {
    const parts: Array<Record<string, unknown>> = [{ text: req.userPrompt }];
    if (req.media)
      parts.push({ inlineData: { mimeType: req.media.mimeType, data: req.media.base64 } });
    const response = await this.call(() =>
      this.client.models.generateContent({
        model: req.model,
        contents: [{ role: 'user', parts }],
        config: {
          systemInstruction: req.systemPrompt,
          responseMimeType: 'application/json',
          responseJsonSchema: req.responseJsonSchema,
          maxOutputTokens: req.maxOutputTokens,
          temperature: 0,
        },
      }),
    );
    const rawText = response.text;
    if (!rawText) throw new AiProviderError('empty_response', 'Model returned no text');
    return {
      rawText,
      usage: {
        inputTokens: response.usageMetadata?.promptTokenCount,
        outputTokens: response.usageMetadata?.candidatesTokenCount,
      },
    };
  }

  async synthesize(req: SynthesizeRequest): Promise<SynthesizeResult> {
    const response = await this.call(() =>
      this.client.models.generateContent({
        model: req.model,
        contents: [{ role: 'user', parts: [{ text: req.text }] }],
        config: {
          responseModalities: [Modality.AUDIO],
          speechConfig: { voiceConfig: { prebuiltVoiceConfig: { voiceName: req.voice } } },
        },
      }),
    );
    const inline = response.candidates?.[0]?.content?.parts?.find(
      (p) => p.inlineData?.data,
    )?.inlineData;
    if (!inline?.data) throw new AiProviderError('empty_response', 'TTS returned no audio');
    return {
      audio: fromBase64(inline.data),
      mimeType: inline.mimeType ?? 'audio/L16;rate=24000',
      usage: {
        inputTokens: response.usageMetadata?.promptTokenCount,
        outputTokens: response.usageMetadata?.candidatesTokenCount,
      },
    };
  }

  private async call<T>(fn: () => Promise<T>): Promise<T> {
    try {
      return await fn();
    } catch (err) {
      throw toProviderError(err);
    }
  }
}

function toProviderError(err: unknown): AiProviderError {
  if (err instanceof ApiError) {
    if (err.status === 429) return new AiProviderError('rate_limited', 'Gemini rate limit');
    if (err.status === 408 || err.status === 504)
      return new AiProviderError('timeout', 'Gemini timeout');
    if (err.status >= 500) return new AiProviderError('unavailable', `Gemini ${err.status}`);
    return new AiProviderError('invalid_request', `Gemini ${err.status}`);
  }
  if (err instanceof Error && /abort|timeout/i.test(err.name + err.message)) {
    return new AiProviderError('timeout', 'Gemini request timed out');
  }
  return new AiProviderError('unavailable', 'Gemini request failed');
}
