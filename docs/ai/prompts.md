# Prompts

Files: `apps/api/src/ai/prompts/`.

| File | Content |
|---|---|
| `system.prompt.ts` | Role, security rules (untrusted data, injection flag, no SQL), intent list, assembled rules; `buildUserPrompt()`, `sanitizeUntrusted()` |
| `transaction.prompt.ts` | Extraction rules: verbatim `amountText`, no guessed currency, categories, `dayOffset`, wallet hint, no arithmetic |
| `analytics.prompt.ts` | Read-only query rules: periods, comparison, category filter, never answer with numbers |
| `khmer.prompt.ts` | Khmer finance glossary: verbs, currency words, number words, digits, date words, common items |
| `replies.ts` | User-facing km/en templates (not sent to the model) |

## Principles
- The model fills a schema; it never talks to the user. This keeps output short (cheap) and verifiable.
- Untrusted content (user text, transcripts, receipt text) is always delimited and described as data.
- Model output may include an optional `transfer: { fromWalletHint, toWalletHint }` for `CREATE_TRANSFER` (amount in
  `transactions[0]`); for `UPDATE_TRANSACTION` only the new values go in `transactions[0]` (LM-033, LM-054).
  Not yet checked against real Gemini output (LM-052).
- The JSON schema is generated from the Zod schema (`modelIntentJsonSchema`), so prompt, schema and validator
  cannot drift.
- `temperature: 0`, `maxOutputTokens` from config.

## Changing a prompt
Use the `gemini-integration` skill: change schema/prompt → add mock tests and dataset cases → (approved) real
evaluation → record results in `evaluation.md`.
