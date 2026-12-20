---
name: code-review
description: Review a LuyMate diff for correctness, regressions, maintainability, performance and AGENTS.md compliance with actionable findings. Use after implementation and before moving a ticket to done.
---

# code-review

## Purpose
Find real defects with enough detail to fix them.

## Activation criteria
Any non-trivial change before `tickets/done/`.

## Required context
Changed-file list (and diff), ticket acceptance criteria, AGENTS.md.

## Workflow
1. Read the diff, then the callers of every changed function (`rg <name>`).
2. Check correctness first: edge cases, error paths, async/await, D1 batch atomicity, idempotency.
3. Check project rules: money/time, AI safety, Khmer completeness, user scoping, no secrets.
4. Check tests: does a test fail if the change breaks? Missing tests are findings.
5. Skip formatting nits (Prettier/dart format handle them).
6. Output PASS/FAIL with findings ordered by severity.

## Project constraints
Read-only. Findings must be concrete (file:line + scenario), not opinions.

## Verification
Each finding is reproducible or clearly reasoned; verdict is consistent with findings.

## Deliverables
PASS/FAIL review report.
