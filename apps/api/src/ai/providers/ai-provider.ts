/**
 * Provider abstraction: the rest of the app never imports a vendor SDK.
 * Providers return *untrusted* raw output; services validate it with Zod.
 */
export interface MediaInput {
  mimeType: string;
  base64: string;
}

export interface UnderstandRequest {
  model: string;
  systemPrompt: string;
  /** User-facing content, already wrapped as untrusted data by the prompt builder. */
  userPrompt: string;
  media?: MediaInput;
  responseJsonSchema: Record<string, unknown>;
  maxOutputTokens: number;
}

export interface SynthesizeRequest {
  model: string;
  text: string;
  voice: string;
}

export interface Usage {
  inputTokens?: number;
  outputTokens?: number;
}

export interface UnderstandResult {
  /** Raw JSON text from the model. Parse + validate before use. */
  rawText: string;
  usage: Usage;
}

export interface SynthesizeResult {
  /** Raw audio bytes and the MIME type reported by the provider. */
  audio: Uint8Array;
  mimeType: string;
  usage: Usage;
}

export type AiErrorKind =
  'rate_limited' | 'unavailable' | 'timeout' | 'invalid_request' | 'empty_response';

export class AiProviderError extends Error {
  constructor(
    readonly kind: AiErrorKind,
    message: string,
  ) {
    super(message);
  }
  get transient(): boolean {
    return this.kind === 'rate_limited' || this.kind === 'unavailable' || this.kind === 'timeout';
  }
}

export interface AiProvider {
  readonly name: string;
  understand(req: UnderstandRequest): Promise<UnderstandResult>;
  synthesize(req: SynthesizeRequest): Promise<SynthesizeResult>;
}
