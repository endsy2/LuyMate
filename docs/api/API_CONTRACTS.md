# API contracts

Base URL (local): `http://localhost:8787`. Live schema: `GET /openapi.json`, UI: `GET /docs`.
Auth: `Authorization: Bearer <JWT>` (HS256, `sub` = user id, `exp` required) on all `/api/v1/*` routes.
Money: integers in minor units with a `currency` (`USD` = cents, `KHR` = riel). Dates: `YYYY-MM-DD` (Asia/Phnom_Penh).
Errors: `{ "error": { "code": "STRING", "message": "human readable" } }`.
Burst limit (LM-131): every `/api/v1/*` request counts against `RATE_LIMIT_PER_MINUTE` (default 60) per user (valid access token)
or per IP when unauthenticated, in fixed one-minute windows; the request over the limit gets `429 RATE_LIMITED` with `Retry-After`
(seconds). `/health` is not limited. CORS is closed by default: no CORS headers unless the origin is listed in `CORS_ALLOWED_ORIGINS`
(comma-separated); the mobile app needs none. Tokens of a deleted account are rejected with `401 UNAUTHENTICATED`.

Status legend: **Implemented** (tested) · **Planned** (ticket).

## Common error codes
| HTTP | Code | Meaning |
|---|---|---|
| 400 | `VALIDATION_ERROR` | Body/form failed validation (field names listed, values not echoed) |
| 401 | `UNAUTHENTICATED`, `REFRESH_TOKEN_REUSED` | Missing/invalid/expired token; refresh token reuse |
| 404 | `NOT_FOUND`, `DRAFT_NOT_FOUND` | Unknown route or resource (also for other users' resources) |
| 403 | `SYSTEM_CATEGORY_READONLY` | Built-in categories cannot be renamed |
| 409 | `WALLET_MISMATCH`, `CURRENCY_MISMATCH`, `DRAFT_ALREADY_CONFIRMED`, `DRAFT_CHANGED`, `CATEGORY_EXISTS`, `EDIT_CONFLICT` | Conflicting state |
| 410 | `DRAFT_EXPIRED` | Draft older than 15 minutes |
| 413 | `PAYLOAD_TOO_LARGE`, `TEXT_TOO_LONG`, `AUDIO_TOO_LARGE`, `AUDIO_TOO_LONG`, `IMAGE_TOO_LARGE` | Input limits (JSON bodies: 64 KB) |
| 415 | `UNSUPPORTED_AUDIO`, `UNSUPPORTED_IMAGE` | Bytes are not an accepted format |
| 429 | `RATE_LIMITED`, `AI_USER_LIMIT_REACHED`, `AI_QUOTA_EXHAUSTED`, `AUTH_RATE_LIMITED` | Burst limit, daily AI limits, sign-in throttles |
| 500 | `INTERNAL_ERROR`, `CONFIG_INVALID` | Server problem |
| 502 | `AI_INVALID_OUTPUT` | Model output failed validation; nothing stored |
| 503 | `AI_DISABLED`, `AI_UNAVAILABLE`, `AI_RATE_LIMITED` | AI off or failing; client should offer manual entry |

---

## System
### `GET /health` — Implemented
`200 {"status":"ok","service":"luymate-api","environment":"development","database":"ok","ai":{"enabled":true,"provider":"mock","tts":true},"time":"…"}`; `503` with `status:"degraded"` if D1 fails.

## Assistant — Implemented
### Shared response: `AssistantResponse`
```json
{
  "requestId": "…",
  "intent": "CREATE_EXPENSE",
  "status": "preview | clarification | answer | unsupported",
  "message": { "text": "សូមពិនិត្យ និងបញ្ជាក់៖\n• ចំណាយ ១២,០០០ ៛ (អាហារ) ថ្ងៃនេះ", "locale": "km" },
  "transcript": "ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ",
  "draft": {
    "id": "drf_…", "expiresAt": 1797566400000, "kind": "transactions | transfer | update | delete",
    "transactions": [{ "type": "expense", "amountMinor": 12000, "currency": "KHR", "categoryKey": "food",
                       "walletId": "wal_…", "localDate": "2026-12-18", "note": null, "amountSource": "text | model | user" }],
    "transfer": null,
    "target": null
  },
  "clarification": { "reasons": ["MISSING_CURRENCY"] },
  "data": { "period": "this_month", "totals": { "USD": 200, "KHR": 8000 } },
  "audio": { "mimeType": "audio/wav", "base64": "UklGR…", "durationMs": 1800 },
  "audioError": "TTS_DISABLED | TTS_UNAVAILABLE | TTS_LIMIT_REACHED | null"
}
```
Clarification reasons: `AMBIGUOUS_INTENT`, `MISSING_AMOUNT`, `AMBIGUOUS_AMOUNT`, `MISSING_CURRENCY`, `MISSING_WALLET`, `INVALID_DATE`, `NO_TRANSACTIONS`,
`CURRENCY_MISMATCH` (transfer between different currencies, or an edit naming another currency; never converted).

Draft kinds (all need `POST /assistant/confirm`; nothing changes before that):
- `transactions` — `transactions[]` are created (CREATE_EXPENSE / CREATE_INCOME, receipts). Editable with `PATCH /assistant/drafts/:id`.
- `transfer` (LM-033) — `transfer: { fromWalletId, toWalletId, fromWalletName, toWalletName, amountMinor, currency, localDate, note }`
  is created between two same-currency wallets ("Move $50 from ABA to cash"). `transactions` is `[]`.
- `delete` (LM-054) — `target: { id, type, amountMinor, currency, categoryKey, walletId, localDate, note }` is the caller's latest
  transaction (newest non-deleted, never a transfer leg); confirm soft-deletes it. No own transactions → `status: "answer"`.
- `update` (LM-054) — `target` is changed to `transactions[0]` (new amount re-derived from the user's words in the same currency; category
  and date only when named; note unchanged).
Confirming `update`/`delete` returns `transactionIds: [target.id]`; if the row was edited after the preview → `409 EDIT_CONFLICT`,
deleted meanwhile → `404 TRANSACTION_NOT_FOUND` (the draft stays pending). Budget questions (`GET_BUDGET_STATUS`, LM-091) return
`status: "answer"` with `data: { month, categoryKey, budgets: [...] }` (same items as `GET /budgets`).

### `POST /api/v1/assistant/chat`
Body `{ "message": "string (1..AI_MAX_TEXT_CHARS)", "locale": "km|en" (default km), "voiceReply": false }` → `200 AssistantResponse`.

### `POST /api/v1/assistant/voice`
`multipart/form-data`: `audio` (file: WAV, M4A/MP4, AAC/ADTS, OGG, MP3, FLAC; detected by magic bytes; ≤ `AI_MAX_AUDIO_BYTES`),
`durationMs` (int, client-measured; WAV duration is verified from the header; for compressed formats the server uses
at least `size × 8 ÷ 320 kbps` (FLAC/WAV: 1,536 kbps), so a 4 MB AAC cannot claim 1 s; ≤ `AI_MAX_AUDIO_SECONDS` → else
`413 AUDIO_TOO_LONG`), `locale`, `voiceReply` (`"true"|"false"`).
→ `200 AssistantResponse` with `transcript`.

### `POST /api/v1/assistant/tts`
Body `{ "text": "string (1..TTS_MAX_TEXT_CHARS)", "locale": "km|en" }` → `200 { "text", "audio": {…}|null, "audioError": …|null }`.
Amounts are normalised to words before synthesis. Text fallback when audio is null.

### `POST /api/v1/assistant/confirm`
Body `{ "draftId": "drf_…", "locale": "km|en" (default km), "voiceReply": false }` →
`200 { "draftId", "replayed": false, "transactionIds": ["drf_…_0"], "message": { "text", "locale" }, "audio", "audioError" }`
(transfer drafts: the two leg ids `drf_…_t_in`, `drf_…_t_out`; ids are sorted).
Messages per kind: transfer `បានផ្ទេរ $៥០.០០ រួចរាល់។` / `Transferred $50.00.`; delete `បានលុបប្រតិបត្តិការ ១២,០០០ ៛។` /
`Deleted the 12,000 ៛ transaction.`; update `បានកែប្រែប្រតិបត្តិការ។ ចំនួនថ្មី ១៥,០០០ ៛។` / `Transaction updated. New amount: 15,000 ៛.`
Repeating the call returns the same ids and message with `"replayed": true` — the message always describes what was
first confirmed, and the ids include rows later deleted through `/transactions`. Another user's draft → 404. Expired → 410.
Edited while this confirm was running → `409 DRAFT_CHANGED`: nothing is saved; show the draft again and let the user confirm it.
`message.text` is built from the saved rows, per currency, e.g. `បានរក្សាទុក ២ ប្រតិបត្តិការ។ ចំណាយ ៨,០០០ ៛ និង $២.០០។`
(Khmer digits for `km`; `Saved 2 transactions. Expense: 8,000 ៛ and $2.00.` for `en`). **Implemented (LM-070).**
With `voiceReply: true`, `audio` is `{ "mimeType": "audio/wav", "base64", "durationMs" }`; if speech is off, over the
daily TTS limit or fails, the save still succeeds: `audio: null` and `audioError` is `TTS_DISABLED`, `TTS_LIMIT_REACHED`
or `TTS_UNAVAILABLE`. Without `voiceReply`, TTS is never called (`audio` and `audioError` are null). A replay calls TTS
again only if `voiceReply: true` is sent again (counts against the daily TTS limit).

### `PATCH /api/v1/assistant/drafts/:id` — Implemented (LM-051)
Body `{ "transactions": [ { "type", "amountMinor", "currency", "categoryKey", "walletId", "localDate", "note" } ], "locale": "km|en" (default km) }`
— full replacement of the item list (1–10 items; system or the caller's custom category keys). Nothing is saved; confirm with `/assistant/confirm` as usual.
Each item is checked like a manual transaction: `amountMinor` positive integer minor units (`400 VALIDATION_ERROR`), above the
ceiling `400 AMOUNT_TOO_LARGE`, `400 CATEGORY_MISMATCH`, `400 FUTURE_DATE`, wallet missing/archived/another user's
`404 WALLET_NOT_FOUND`, currency ≠ wallet currency `409 CURRENCY_MISMATCH`.
→ `200 { "id", "expiresAt", "transactions": [ …items with "amountSource" ], "message": { "text", "locale" } }`. `message` is a fresh
preview (same template as chat). `amountSource` is set by the server: `"user"` when the amount or currency differs from the
item at the same index, otherwise the earlier value (`"text"`/`"model"`). `expiresAt` restarts at 15 minutes.
Errors: another user's or unknown draft `404 DRAFT_NOT_FOUND`, confirmed `409 DRAFT_ALREADY_CONFIRMED`, expired `410 DRAFT_EXPIRED`.

### Clarification follow-up (LM-053) — Implemented
When a create request ends in `clarification` only because the amount and/or currency is missing (`MISSING_AMOUNT`,
`MISSING_CURRENCY`), the server keeps the validated partial items (decimal amount, currency, category, day; never the words or
transcript) for 10 minutes, one per user. If the user's next `/assistant/chat` message is only an amount and/or currency
(`រៀល`, `riel`, `ដុល្លារ`, `$`, `៥០០០`, `១ម៉ឺនរៀល`), it completes the earlier request and returns the normal `preview` without a
model call (no AI usage counted). Any other request clears the context. Voice replies are not used for follow-up.

### `POST /api/v1/assistant/receipt`
`multipart/form-data`: `image` (JPEG/PNG/WebP, ≤ `AI_MAX_IMAGE_BYTES`), `locale`, `voiceReply`, `store` (`"true"|"false"`, default
`false`) → `200 AssistantResponse` (draft preview). Without `store=true` the image is never stored. With `store=true` (explicit consent,
LM-111) the image is kept in R2 after a successful extraction for `RECEIPT_RETENTION_DAYS` (default 30) and the response adds
`"receiptId": "rcp_…"`.

### Receipts — Implemented (LM-111)
- `GET /api/v1/receipts/:id` → `200` image bytes (`content-type` = stored type, `cache-control: private, no-store`). Owner only:
  another user's or unknown id → `404 RECEIPT_NOT_FOUND`. Access is through the authenticated API (no public or signed R2 URLs).
- `DELETE /api/v1/receipts/:id` → `204`; removes the R2 object and the record. Expired receipts are purged by the daily cron
  (`0 3 * * *` UTC); account deletion removes all of them.

## Auth — Implemented (LM-010)
Prototype, password-less device sign-in. No `Authorization` header needed on these two routes.

### `POST /api/v1/auth/register-device`
Body `{ "deviceId": "<UUID generated once per install, kept in secure storage>", "locale": "km|en" (default km) }`.
- New device → `201 { "userId", "accessToken", "refreshToken", "expiresIn": 3600 }` (creates the user and, in the same D1 batch, two cash wallets
  at opening balance 0: KHR and USD, named `សាច់ប្រាក់ រៀល` / `សាច់ប្រាក់ ដុល្លារ` for `km`, `Cash KHR` / `Cash USD` for `en`).
- Known device → `200` same shape and same `userId`; the device's earlier refresh tokens are revoked.
- `400 VALIDATION_ERROR` (deviceId must be a UUID), `429 AUTH_RATE_LIMITED` (more than `AUTH_REGISTER_PER_IP_HOUR` new
  devices per IP per hour, or more than `AUTH_TOKENS_PER_DEVICE_HOUR` sign-ins per device per hour).

### `POST /api/v1/auth/refresh`
Body `{ "refreshToken": "..." }` → `200 { "accessToken", "refreshToken", "expiresIn": 3600 }`. Rotation: the presented token
is revoked and a new one issued. `401 UNAUTHENTICATED` for unknown/expired tokens; `401 REFRESH_TOKEN_REUSED` when a
revoked token is presented, which also revokes every token in that session family (the client must register again).

Tokens: access = HS256 JWT `{ sub, iat, exp (+1 h), typ: "access" }`; refresh = 256-bit random string, 30-day lifetime,
stored only as SHA-256. Security note: the deviceId is the device credential; treat it like a password on the client.

---

## Resource endpoints


### Users — Implemented (LM-012)
- `GET /api/v1/users/me` → `200 { "id", "displayName": "…"|null, "locale": "km|en" }` (the caller only).
- `PATCH /api/v1/users/me` `{ "displayName"?: string ≤ 50 | null, "locale"?: "km|en" }` → `200` profile. Blank or null name clears it.
  `400 VALIDATION_ERROR` for other locales, longer names, an empty body or unknown fields. `401` without token.

### Wallets — Implemented (LM-021)
Item: `{ "id", "name", "currency": "USD|KHR", "balanceMinor", "archived" }`; `balanceMinor` = opening balance + income − expense
(non-deleted rows) in the wallet's own currency.
- `GET /api/v1/wallets` → `200 { "wallets": [...] }`, all of the caller's wallets including archived ones (flagged), oldest first.
- `POST /api/v1/wallets` `{ "name": 1–40 chars, "currency": "USD|KHR", "openingBalanceMinor": int ≥ 0 (default 0) }` → `201` item.
  Other currencies or a fractional/negative balance → `400 VALIDATION_ERROR`.
- `PATCH /api/v1/wallets/:id` `{ "name"?, "archived"?: boolean }` → `200` item. Currency is immutable: sending `currency` → `400`.
  Archived wallets are not used by the assistant or for new transactions.
- `DELETE /api/v1/wallets/:id` → `200 { "deleted": true, "archived": false }` for a wallet with no transactions; a wallet with any
  transaction (including deleted ones) is archived instead: `{ "deleted": false, "archived": true }`.
- Another user's wallet → `404 WALLET_NOT_FOUND`.

### Transactions — Implemented (LM-030)
Bearer auth on all routes; only the caller's transactions are visible. Item:
`{ "id", "clientId", "walletId", "type": "expense|income", "amountMinor", "currency", "categoryKey", "localDate", "note", "source", "createdAt", "updatedAt" }`.

- `GET /api/v1/transactions?from=&to=&walletId=&categoryKey=&cursor=&limit=` → `200 { "items": [...], "nextCursor": "…" | null }`.
  Newest first; `limit` 1–100 (default 50); pass `nextCursor` back as `cursor` for the next page. Deleted rows are
  never listed. `400` for bad dates, limits or cursors.
- `POST /api/v1/transactions` `{ "clientId": "<uuid>", "walletId", "type", "amountMinor", "currency", "categoryKey", "localDate", "note"? }`
  → `201` item. The same `clientId` again → `200` with the stored item (the repeated body is ignored). Errors:
  `400 VALIDATION_ERROR` (e.g. `amountMinor` ≤ 0 or not an integer), `400 AMOUNT_TOO_LARGE`, `400 FUTURE_DATE`,
  `400 CATEGORY_MISMATCH` (category kind ≠ type), `404 WALLET_NOT_FOUND` (missing, archived or another user's),
  `404 TRANSACTION_NOT_FOUND` (that `clientId`'s transaction was deleted), `409 CURRENCY_MISMATCH` (≠ wallet currency).
  `categoryKey` is a system key or one of the caller's custom keys (LM-040); unknown or another user's key → `400 UNKNOWN_CATEGORY`.
- `PATCH /api/v1/transactions/:id` with any subset of `walletId, type, amountMinor, currency, categoryKey, localDate, note`
  → `200` item with `updatedAt` set. The merged result is re-checked with the same rules (moving to a USD wallet needs
  `currency: "USD"` and a cents amount). A row may be edited while its wallet is archived, but nothing can be moved
  into an archived wallet. `400` for an empty body; `404` for a missing, deleted or another user's id;
  `409 EDIT_CONFLICT` if the row changed between read and write (reload and retry). A blank `note` is stored as `null`.
- `DELETE /api/v1/transactions/:id` → `204`; sets `deleted_at`, so lists, daily/period totals and wallet balances stop
  counting it. `404` if missing, already deleted or another user's.

### Categories — Implemented (LM-040)
- `GET /api/v1/categories` → `200 { "categories": [{ "key", "kind": "expense|income", "nameKm", "nameEn", "system" }] }`: the 15 system
  categories first, then the caller's custom ones (never another user's).
- `POST /api/v1/categories` `{ "kind", "nameKm": 1–40 (required), "nameEn": 1–40 }` → `201` item. The key is derived from `nameEn`
  (`"Street food"` → `c_street_food`; always prefixed `c_`, so it never collides with a system key). Same key again for this user →
  `409 CATEGORY_EXISTS`; another user may have the same key.
- `PATCH /api/v1/categories/:key` `{ "nameKm"?, "nameEn"? }` → `200` (key unchanged). System key → `403 SYSTEM_CATEGORY_READONLY`;
  unknown or another user's key → `404 CATEGORY_NOT_FOUND`.
- Custom keys work in `POST/PATCH /transactions`, `GET /transactions?categoryKey=`, budgets and `PATCH /assistant/drafts/:id`
  (the model itself only proposes system keys).

### Analytics — LM-080, LM-082, LM-083
`GET /api/v1/analytics/daily?date=YYYY-MM-DD` — **Implemented (LM-080).** Bearer auth. `date` defaults to today in
Asia/Phnom_Penh. → `200 { "date", "expense": { "USD": 200, "KHR": 8000 }, "income": { "USD": 0, "KHR": 0 }, "count": 2 }`
(minor units per currency; `count` = transactions that day). `400 VALIDATION_ERROR` for a malformed or impossible date
(e.g. `2026-02-30`), `401` without a valid access token. Only the caller's own, non-deleted transactions are counted.
`GET /api/v1/analytics/monthly?month=YYYY-MM` — **Implemented (LM-082).** `month` defaults to the current month (Asia/Phnom_Penh).
→ `200 { "month", "from", "to", "expense": {USD,KHR}, "income": {USD,KHR}, "count", "byCategory": [{ "categoryKey", "nameKm", "nameEn", "currency", "totalMinor" }] }`.
`byCategory` = expense only, one row per (category, currency), largest first; draw one chart per currency, never combined.
`400 VALIDATION_ERROR` for a malformed month (e.g. `2026-13`).
`GET /api/v1/analytics/compare?period=this_month&compareTo=last_month` — **Implemented (LM-083).** `period` ∈ `today|yesterday|this_week|this_month|last_month`
(default `this_month`); `compareTo` defaults to the natural previous period (this_month → last_month, today → yesterday).
→ `200 { "current": { "period", "from", "to", "expense", "income" }, "comparison": {…}, "difference": { "expense": {USD,KHR}, "income": {USD,KHR} } }`
with `difference = current − comparison`, computed per currency in the backend (may be negative).

### Budgets — Implemented (LM-090)
Item: `{ "id", "categoryKey", "nameKm", "nameEn", "currency", "month": "YYYY-MM", "limitMinor", "spentMinor", "remainingMinor" }`.
`spentMinor` = non-deleted expenses of that category, currency and month (computed in SQL; other currencies and transfers never
count); `remainingMinor = limit − spent` (negative when over budget).
- `GET /api/v1/budgets?month=YYYY-MM` (default this month) → `200 { "month", "budgets": [...] }` (the caller's only).
- `PUT /api/v1/budgets` `{ "categoryKey", "currency", "month", "limitMinor": int > 0 }` → `200` item. Unique per user/category/currency/month:
  a second PUT replaces the limit (same `id`). Income category → `400 CATEGORY_MISMATCH`; unknown → `400 UNKNOWN_CATEGORY`.
- `DELETE /api/v1/budgets/:id` → `204`; another user's → `404 BUDGET_NOT_FOUND`.

### Transfers — Implemented (LM-033)
Item: `{ "id", "clientId", "fromWalletId", "toWalletId", "amountMinor", "currency", "localDate", "note", "createdAt" }`.
A transfer writes two linked transaction rows (expense leg on the source, income leg on the destination, `transfer_id` set) in one
D1 batch, so both balances change atomically. Legs count in wallet balances but never in daily/monthly totals, budgets or
`GET /transactions`, and cannot be edited or deleted through `/transactions` (404).
- `POST /api/v1/transfers` `{ "clientId": uuid, "fromWalletId", "toWalletId", "amountMinor", "currency", "localDate"?, "note"? }` → `201`
  (same `clientId` again → `200` replay). Different currencies → `409 CURRENCY_MISMATCH` (no conversion); same wallet → `400 SAME_WALLET`;
  missing/archived/another user's wallet → `404 WALLET_NOT_FOUND`; `400 AMOUNT_TOO_LARGE`, `400 FUTURE_DATE`.
- `GET /api/v1/transfers?limit=` → `200 { "items": [...] }` newest first.
- `DELETE /api/v1/transfers/:id` → `204`; soft-deletes the transfer and both legs together. Unknown/other user's → `404`.

### Savings goals — Implemented (LM-100)
Item: `{ "id", "name", "currency", "targetMinor", "savedMinor", "remainingMinor", "targetDate": "YYYY-MM-DD"|null, "createdAt" }`;
`savedMinor` = sum of contributions (minor units of the goal currency), `remainingMinor = max(0, target − saved)`.
- `GET /api/v1/savings-goals` → `200 { "goals": [...] }`. `POST /api/v1/savings-goals` `{ "name", "currency", "targetMinor": int > 0, "targetDate"? }` → `201`.
- `POST /api/v1/savings-goals/:id/contributions` `{ "clientId": uuid, "walletId", "amountMinor": int > 0, "localDate"? }` → `201` goal with new
  progress (`200` replay for the same `clientId`). Wallet currency ≠ goal currency → `409 CURRENCY_MISMATCH`; another user's goal or wallet → `404`.
- Prototype decision: a contribution records an allocation only; it does not change the wallet balance. A wallet with contributions is
  archived instead of deleted.

### Privacy — Implemented (LM-132)
- `GET /api/v1/users/me/export` → `200` JSON (`content-disposition: attachment`): `{ exportedAt, user, wallets, categories (custom),
  transactions (including deleted and transfer legs), transfers, budgets, savingsGoals, savingsContributions, receipts (metadata;
  images via `GET /receipts/:id`), devices (id, createdAt, lastSeenAt), aiUsage (kind, requestType, model, success, localDate) }`.
  Only the caller's rows; no hashes, tokens or storage keys. Pending drafts and clarification contexts (minutes-long) are not included.
- `DELETE /api/v1/users/me?confirm=DELETE` → `202 { "deleted": true }`. Irreversible: deletes the receipt images in R2, then every row of
  the user in one D1 batch (wallets, categories, transactions, transfers, budgets, savings, drafts, contexts, devices, refresh tokens,
  user); AI usage rows are kept only anonymized (`user_id = "deleted"`) for app-wide quotas. Refresh tokens stop working at once and
  remaining access tokens get `401`. Missing/other `confirm` → `400 VALIDATION_ERROR`. Repeating the call with the old access token
  answers `202` again (nothing left to delete).
