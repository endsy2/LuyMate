import { CATEGORY_KEYS } from '../../db/system-categories';

export const TRANSACTION_RULES = `
Transaction extraction rules:
- Extract every transaction in the input as a separate item (up to 10).
- amountText: copy the money words EXACTLY as the user wrote or said them, including the currency
  word or symbol if present (e.g. "១២០០០ រៀល", "$2", "បីម៉ឺនរៀល", "5 dollars"). Do not translate or reformat.
- amount: your reading of the number as a plain decimal string (e.g. "12000", "2.5"), or null.
- currency: "USD" or "KHR" only when the user stated it. If no currency was stated, use null. Never guess.
- If the amount is missing or unclear, set amount and amountText to null and clarificationNeeded = true.
- categoryKey: one of ${CATEGORY_KEYS.join(', ')}; null if unsure.
- dayOffset: 0 for today, -1 for yesterday, etc. Use isoDate only for an explicit calendar date. Null if not stated.
- walletHint: the wallet/account name only if the user named one (e.g. "ABA", "cash"), else null.
- Do not calculate totals, balances or conversions. The application does all arithmetic.
`.trim();
