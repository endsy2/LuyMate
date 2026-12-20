---
name: plan-feature
description: Turn a LuyMate feature request into a short technical plan with tasks, file ownership, risks and acceptance criteria. Use before implementing anything larger than a small fix.
---

# plan-feature

## Purpose
Produce just enough design to implement safely, without re-scanning the repo.

## Activation criteria
New feature, cross-module change, schema/API change, or the user asks for a plan. Skip for small fixes.

## Required context
`docs/HANDOFF.md`, `docs/ROADMAP.md`, `docs/ARCHITECTURE.md`, the related ticket(s), API/DB design docs for touched areas.

## Workflow
1. Restate the goal and non-goals in 2–3 lines; list open product questions (ask only blocking ones).
2. Check what already exists (ticket `done/`, `docs/HANDOFF.md`, targeted `rg`), reuse it.
3. Define API contract and DB changes if any (link to `docs/api/API_CONTRACTS.md`, `docs/architecture/DATABASE_DESIGN.md`).
4. Split into tasks with explicit file ownership; mark which can run in parallel (max 3, never shared files).
5. Write acceptance criteria and the exact checks that prove them.
6. If it is EGM-sized (new system, risky state logic), suggest the EGM workflow instead of continuing.

## Project constraints
Follow AGENTS.md rules (money, time, AI safety, Khmer). No new services or dependencies without user approval.

## Verification
Every acceptance criterion maps to a test or a named manual check; every task has an owner and files.

## Deliverables
Plan (in the ticket or `docs/designs/<feature>.md`), updated/created tickets via `write-ticket`.
