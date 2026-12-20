# Model configuration

All values are environment variables validated in `apps/api/src/env.ts`. Non-secret defaults are in
`apps/api/wrangler.jsonc` `vars`; secrets go in `apps/api/.dev.vars` (local) or `wrangler secret put` (remote).

| Variable | Default | Notes |
|---|---|---|
| `AI_ENABLED` | `true` | Master switch. `false` → `503 AI_DISABLED`, provider never called. |
| `AI_PROVIDER` | `mock` | `mock` or `gemini`. `mock` is rejected when `APP_ENV=production`. |
| `GEMINI_API_KEY` | — (secret) | Required only when `AI_PROVIDER=gemini`. Never commit. |
| `GEMINI_MODEL` | `gemini-3.5-flash-lite` | Understanding model (text, audio, image input; JSON output). |
| `GEMINI_TTS_MODEL` | `gemini-3.8-flash-lite-tts` | Speech model. |
| `TTS_ENABLED` | `true` | `false` → `audioError: TTS_DISABLED`, no TTS call. |
| `TTS_VOICE` | `Kore` | Any prebuilt Gemini TTS voice name. |
| `AI_USER_DAILY_LIMIT` / `TTS_USER_DAILY_LIMIT` | 50 / 30 | Per user per Phnom Penh day. |
| `AI_APP_DAILY_LIMIT` / `TTS_APP_DAILY_LIMIT` | 1000 / 500 | Whole app per day. |
| `AI_MAX_AUDIO_SECONDS` / `AI_MAX_AUDIO_BYTES` | 60 / 4,000,000 | Voice input limits. |
| `AI_MAX_IMAGE_BYTES` | 5,000,000 | Receipt image limit. |
| `AI_MAX_TEXT_CHARS` / `TTS_MAX_TEXT_CHARS` | 1000 / 500 | Input text limits. |
| `AI_MAX_OUTPUT_TOKENS` | 1024 | Structured output cap. |
| `AI_TIMEOUT_MS` | 20000 | SDK `httpOptions.timeout`. |
| `AI_MAX_RETRIES` / `AI_RETRY_BASE_MS` | 2 / 300 | Retries only 429/5xx/timeout, exponential backoff. |

## Verified facts (checked 2026-12-18)
- `gemini-3.5-flash-lite`: listed as stable on the Gemini API model page; supports structured output and function
  calling; text/image/video/audio/PDF input.
- `gemini-3.8-flash-lite-tts`: model page lists Khmer among supported languages; input text only, output audio;
  structured output / function calling not supported. Speech docs say TTS needs API version `v1beta`
  (the provider sets `httpOptions.apiVersion: 'v1beta'`).
- `@google/genai` 3.11.1 types include `responseJsonSchema`, `responseModalities`,
  `speechConfig.voiceConfig.prebuiltVoiceConfig.voiceName`.
- Audio output may be a WAV container or headerless 16-bit PCM (`audio/L16;rate=24000`); `toWav()` handles both.

## Not yet verified against the live API (needs approved paid run, LM-052)
- That Gemini accepts the Zod-generated JSON schema (`anyOf` with `null`, `additionalProperties: false`) as-is.
- Real TTS response MIME type and voice quality for Khmer.
- Pricing (kept `null` in `src/ai/config/pricing.ts`).

The app never substitutes a different model: if a configured model fails, the request fails with
`AI_UNAVAILABLE` and the user can enter the transaction manually.
