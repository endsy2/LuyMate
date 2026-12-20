---
name: security-review
description: Defensive security review of a LuyMate change: auth, authorization, data isolation, input validation, prompt injection, uploads, logging and secrets. Use for any auth, AI, upload, data-export or config change.
---

# security-review

## Purpose
Stop exploitable or privacy-leaking changes before they land.

## Activation criteria
Changes to `lib/auth.ts`, routes, assistant/AI flow, uploads, logs, env/config, data export/deletion.

## Required context
Changed-file list or diff, `docs/architecture/SYSTEM_DESIGN.md` (Security), AGENTS.md Security rules.

## Workflow
1. Identity: only from verified JWT `sub`; expiry required; no user id from body/query/AI output.
2. Authorization: every query user-scoped; foreign resources → 404; drafts/transactions cannot cross users.
3. Input: Zod at every boundary; size/duration/type limits on audio/images (magic bytes, not MIME claims).
4. AI: untrusted content delimited; model output validated; no write without confirmation; no SQL from model.
5. Data: no secrets, prompts, transcripts, audio or amounts in logs or `ai_usage`; secrets only in `.dev.vars`/Wrangler secrets.
6. Report PASS/FAIL with findings.

## Project constraints
Read-only review; defensive scope only.

## Verification
Each finding: severity, `file:line`, exploit scenario, fix. Tests exist for cross-user access and auth failures.

## Deliverables
PASS/FAIL report with ranked findings.
