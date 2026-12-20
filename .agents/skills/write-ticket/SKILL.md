---
name: write-ticket
description: Create or update a LuyMate ticket (LM-XXX) from the template with measurable acceptance criteria. Use when adding backlog items, splitting work, or recording a bug.
---

# write-ticket

## Purpose
Make each ticket small, independently verifiable and ready for an agent to pick up.

## Activation criteria
New work item, bug, or a plan that needs to become tickets.

## Required context
`tickets/TEMPLATE.md`, `tickets/README.md`, existing ticket IDs (`ls tickets/*/`).

## Workflow
1. Pick the next free ID: `ls tickets/*/ | grep -o 'LM-[0-9]*' | sort -u | tail -1`, then +1 within the epic's range.
2. Copy `tickets/TEMPLATE.md` to `tickets/backlog/LM-XXX-short-slug.md`; fill every section.
3. Acceptance criteria: observable and testable (status codes, values in minor units, Khmer strings).
4. Add priority (P0/P1/P2), size (S/M/L), epic, dependencies, recommended agents.
5. Move to `tickets/ready/` only when dependencies are done and no product question is open.

## Project constraints
One outcome per ticket; split anything sized L that can be split. No real user data in examples.

## Verification
Template sections all present; IDs unique: `ls tickets/*/ | grep -o 'LM-[0-9]*' | sort | uniq -d` prints nothing.

## Deliverables
Ticket file(s) in the right status folder; roadmap/backlog index updated if the ticket is new.
