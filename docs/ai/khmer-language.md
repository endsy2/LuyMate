# Khmer language support

## Input understanding
- The model gets a Khmer finance glossary (`khmer.prompt.ts`) and must copy money spans verbatim (`amountText`).
- `findMoneySpan()` first checks that span against the user's words: it must cover whole numbers. "5000" of "15000", `$1` of
  `$1.50` or `ពីរពាន់` of `មួយម៉ឺនពីរពាន់` is refused and the user is asked. An AI `amount` that disagrees also asks.
- The backend parses `amountText` with `parseMoneyText()` (`apps/api/src/lib/khmer-number.ts`):
  - Khmer digits ០-៩ → 0-9; thousands separators `1,200`; decimals `4.50`.
  - Number words: មួយ…ប្រាំបួន, ដប់, ម្ភៃ…កៅសិប, រយ (100), ពាន់ (1,000), ម៉ឺន (10,000), សែន (100,000), លាន (1,000,000),
    កន្លះ (half of the last unit), and digit+word mixes (`៣ម៉ឺន`, `1.5 ម៉ឺន`, `៥ ពាន់`).
  - Currency markers: `$`, USD, dollar(s), ដុល្លារ → USD; `៛`, KHR, riel, រៀល → KHR; `សេន`/cents adds cents to USD.
  - Ambiguity is flagged, never guessed: both currencies in one span, `12.000 រៀល` (dot as thousands separator?),
    unknown trailing numbers.
- Relative dates (ថ្ងៃនេះ, ម្សិលមិញ, this week…) are converted by the model to `dayOffset`; the backend resolves the
  date in Asia/Phnom_Penh and rejects future or > 1-year-old dates.
- Mixed Khmer/English input is normal and covered by 8 dataset cases.

## Output
- Replies are templates in `replies.ts` with Khmer and English variants; Khmer replies show Khmer digits
  (`១២,០០០ ៛`, `$២.០០`).
- Speech: `normalizeForSpeech()` rewrites amounts into Khmer words before TTS so the exact value is pronounced
  (`$2.50` → ពីរដុល្លារ ហាសិបសេន; `12,000 ៛` → មួយម៉ឺនពីរពាន់រៀល). `numberToKhmerWords()` round-trips through the parser (tested).
- Mobile: Khmer is the default locale (`app_km.arb`), Noto Sans Khmer with line height ≥ 1.5 (font files: LM-005).

## Needs native-speaker review
Reply templates, category names and the glossary were written for the prototype and should be reviewed by a native
Khmer speaker during the pilot (LM-072, LM-143).
