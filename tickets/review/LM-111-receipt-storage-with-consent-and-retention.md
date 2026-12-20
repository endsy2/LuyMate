# LM-111 — Receipt storage with consent and retention

| Field | Value |
|---|---|
| Ticket ID | LM-111 |
| Epic | EPIC 12 — Receipt Scanning |
| Priority | P2 |
| Size | M |
| Status | review |
| Recommended agents | security-reviewer, backend-engineer |
| Parallel with | — |

## Objective
Optionally keep receipt images in R2 with explicit consent and retention.

## Background
Images are not stored by default.

## Scope
- Consent flag
- R2 put/get scoped by user, retention job

## Out of scope
- —

## Dependencies
- LM-110

## Acceptance criteria
- [x] No image stored without consent
- [ ] Signed, user-scoped access only (user-scoped via authenticated API: done; signed URLs: not implemented)
- [x] Deletion removes R2 objects

## Technical requirements
- Free-tier R2 only; user approves bucket creation

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/api/src/modules/receipts/**`

## Risks
- Privacy (decision required)

## Completion evidence
_API part completed 2026-12-18 by backend-engineer (Claude Code). Not deployed; local R2 bucket only (no remote bucket created)._

| Criterion | Evidence | Status |
|---|---|---|
| No image stored without consent | `test/receipts.test.ts` "no image is stored without consent (default and store=false)" (0 rows, 0 R2 objects); runtime: upload without `store` → no `receiptId` | MET |
| Signed, user-scoped access only | Owner-only download through the authenticated API (`GET /api/v1/receipts/:id`, JWT `sub` + row lookup, `cache-control: private, no-store`); test "only the owner can download it; others get 404"; runtime: owner 200, other user 404. No signed/public R2 URLs exist (presigned URLs would need R2 S3 API credentials, a new secret — skipped) | PARTIAL: user-scoped MET; "signed URL" not implemented (proxy instead) |
| Deletion removes R2 objects | test "deletion removes the R2 object; another user cannot delete it"; retention purge test; account deletion test in `test/privacy.test.ts`; runtime: DELETE 204 → GET 404 | MET |

Endpoints: `POST /assistant/receipt` gains `store` (default false) and returns `receiptId`; `GET/DELETE /api/v1/receipts/:id`.
Retention: `RECEIPT_RETENTION_DAYS` (default 90); daily cron `0 3 * * *` in `wrangler.jsonc` runs `src/scheduled.ts` → `purgeExpiredReceipts` (test "retention purge…";
runtime: `wrangler dev --test-scheduled` + `/__scheduled` → `{"event":"scheduled","receiptsPurged":0,…}`).
Migration: `apps/api/migrations/0008_receipts.sql`. Files: `src/modules/receipts/{receipts.routes.ts,receipts.service.ts}`, `src/scheduled.ts`, `src/index.ts` (fetch + scheduled),
`src/modules/assistant/assistant.routes.ts`, `src/ai/schemas/assistant-response.schema.ts` (`receiptId`), `src/env.ts`, `wrangler.jsonc`, `test/receipts.test.ts`.
Decisions: stored only after a successful extraction, linked to the draft (`draft_id`); key `receipts/<userId>/<id>`; the R2 object is removed if the DB insert fails.
Privacy decision still open for the user: retention length (90 days default) and whether a remote bucket may be created (needs approval; free tier).
Regression proof: storing whenever the field is present fails the consent test.
Checks: `pnpm check` PASS (272 tests). Runtime (`wrangler dev --port 8788`): see rows above.

Coordinator: PARTIAL — images are served only to their owner via the authenticated API, but signed R2 URLs were not built (they need R2 S3 credentials, a new secret: user decision). Retention default 90 days and creating a remote bucket also need the user's decision. Kept in review.
