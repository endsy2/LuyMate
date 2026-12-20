import { AppError } from '../../lib/errors';
import type { MediaInput } from '../providers/ai-provider';

const ascii = (b: Uint8Array, s: number, e: number) => String.fromCharCode(...b.subarray(s, e));

export function sniffImage(bytes: Uint8Array): 'image/jpeg' | 'image/png' | 'image/webp' | null {
  if (bytes.length < 12) return null;
  if (bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return 'image/jpeg';
  const png = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  if (png.every((b, i) => bytes[i] === b)) return 'image/png';
  if (ascii(bytes, 0, 4) === 'RIFF' && ascii(bytes, 8, 12) === 'WEBP') return 'image/webp';
  return null;
}

/**
 * Validates a receipt image for inline extraction. The image is stored in R2 only when the user
 * explicitly consents (`store=true` on /assistant/receipt, LM-111), with a retention limit.
 */
export function receiptMedia(
  bytes: Uint8Array,
  maxBytes: number,
  toBase64: (b: Uint8Array) => string,
): MediaInput {
  if (bytes.length > maxBytes)
    throw new AppError(413, 'IMAGE_TOO_LARGE', 'Receipt image is too large');
  const mimeType = sniffImage(bytes);
  if (!mimeType)
    throw new AppError(415, 'UNSUPPORTED_IMAGE', 'Receipt must be a JPEG, PNG or WebP image');
  return { mimeType, base64: toBase64(bytes) };
}
