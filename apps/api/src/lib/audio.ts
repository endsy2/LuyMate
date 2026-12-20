/** Audio formats accepted for voice input (subset of Gemini-supported inline audio). */
export const AUDIO_MIME_TYPES = [
  'audio/wav',
  'audio/mp4',
  'audio/m4a',
  'audio/aac',
  'audio/ogg',
  'audio/mpeg',
  'audio/flac',
] as const;
export type AudioMimeType = (typeof AUDIO_MIME_TYPES)[number];

const ascii = (bytes: Uint8Array, start: number, end: number) =>
  String.fromCharCode(...bytes.subarray(start, end));

/** Identify audio by magic bytes; the client-declared MIME type is not trusted. */
export function sniffAudio(bytes: Uint8Array): AudioMimeType | null {
  if (bytes.length < 12) return null;
  if (ascii(bytes, 0, 4) === 'RIFF' && ascii(bytes, 8, 12) === 'WAVE') return 'audio/wav';
  if (ascii(bytes, 0, 4) === 'OggS') return 'audio/ogg';
  if (ascii(bytes, 0, 4) === 'fLaC') return 'audio/flac';
  if (ascii(bytes, 4, 8) === 'ftyp') return 'audio/mp4'; // m4a / mp4 container (AAC)
  if (ascii(bytes, 0, 3) === 'ID3') return 'audio/mpeg';
  if (bytes[0] === 0xff && (bytes[1]! & 0xf6) === 0xf0) return 'audio/aac'; // ADTS
  if (bytes[0] === 0xff && (bytes[1]! & 0xe0) === 0xe0) return 'audio/mpeg'; // MPEG frame sync
  return null;
}

/**
 * Highest plausible bitrate per format (bits/s). Dividing the size by it gives a lower bound on the
 * duration that the client cannot fake with a small `durationMs`. Voice recordings are far below
 * these ceilings (the app records ~64–128 kbps AAC), so honest uploads are never rejected.
 */
const MAX_BITRATE_BPS: Record<AudioMimeType, number> = {
  'audio/wav': 1_536_000, // 48 kHz 16-bit stereo PCM
  'audio/flac': 1_536_000,
  'audio/mp4': 320_000,
  'audio/m4a': 320_000,
  'audio/aac': 320_000,
  'audio/mpeg': 320_000, // MP3 maximum
  'audio/ogg': 320_000,
};

/** Minimum duration (ms) that `byteLength` bytes of `mime` audio must last. */
export function minDurationMs(byteLength: number, mime: AudioMimeType): number {
  return Math.floor((byteLength * 8 * 1000) / MAX_BITRATE_BPS[mime]);
}

/** Duration of a PCM WAV file from its header, or null if not parseable. */
export function wavDurationMs(bytes: Uint8Array): number | null {
  if (sniffAudio(bytes) !== 'audio/wav') return null;
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  let offset = 12;
  let byteRate = 0;
  while (offset + 8 <= bytes.length) {
    const id = ascii(bytes, offset, offset + 4);
    const size = view.getUint32(offset + 4, true);
    if (id === 'fmt ' && offset + 20 <= bytes.length) byteRate = view.getUint32(offset + 16, true);
    if (id === 'data') return byteRate > 0 ? Math.round((size / byteRate) * 1000) : null;
    offset += 8 + size + (size % 2);
  }
  return null;
}

/** Wrap raw 16-bit little-endian mono PCM in a WAV container. */
export function pcmToWav(pcm: Uint8Array, sampleRate = 24_000, channels = 1): Uint8Array {
  const out = new Uint8Array(44 + pcm.length);
  const view = new DataView(out.buffer);
  const write = (offset: number, s: string) => {
    for (let i = 0; i < s.length; i++) out[offset + i] = s.charCodeAt(i);
  };
  const byteRate = sampleRate * channels * 2;
  write(0, 'RIFF');
  view.setUint32(4, 36 + pcm.length, true);
  write(8, 'WAVE');
  write(12, 'fmt ');
  view.setUint32(16, 16, true);
  view.setUint16(20, 1, true); // PCM
  view.setUint16(22, channels, true);
  view.setUint32(24, sampleRate, true);
  view.setUint32(28, byteRate, true);
  view.setUint16(32, channels * 2, true);
  view.setUint16(34, 16, true);
  write(36, 'data');
  view.setUint32(40, pcm.length, true);
  out.set(pcm, 44);
  return out;
}

export function toBase64(bytes: Uint8Array): string {
  let binary = '';
  for (let i = 0; i < bytes.length; i += 0x8000) {
    binary += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  }
  return btoa(binary);
}

export function fromBase64(b64: string): Uint8Array {
  const binary = atob(b64);
  const out = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) out[i] = binary.charCodeAt(i);
  return out;
}
