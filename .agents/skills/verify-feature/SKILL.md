---
name: verify-feature
description: Verify a LuyMate change the way a user would see it: run lint, typecheck, tests, and a runtime check (wrangler dev + curl, or Flutter run), then map results to acceptance criteria. Use before claiming any ticket is done.
---

# verify-feature

## Purpose
Turn 'it should work' into evidence.

## Activation criteria
End of implementation, after fixes, or when asked whether something works.

## Required context
Ticket acceptance criteria; changed files.

## Workflow
1. API: `pnpm check` (from root). Mobile: `cd apps/mobile && flutter analyze && flutter test`.
2. Runtime (API): `pnpm --filter @luymate/api db:migrate:local`, `pnpm dev:api`, get a token with
   `JWT_SECRET=$(sed -n 's/^JWT_SECRET=//p' apps/api/.dev.vars) pnpm --filter @luymate/api exec tsx scripts/dev-token.ts`, then curl the endpoints.
3. Runtime (mobile): `flutter run` on an emulator against the local API.
4. Map each acceptance criterion to evidence: MET / UNMET / NOT VERIFIED.
5. Stop background servers you started.

## Project constraints
Static checks are not runtime proof. Never mark NOT VERIFIED items as done.

## Verification
Table of criteria with evidence; commands and outcomes listed verbatim (trimmed).

## Deliverables
Verification report added to the ticket's Completion evidence.
