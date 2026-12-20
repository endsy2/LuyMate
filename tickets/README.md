# Tickets

Folder = status: `backlog/` → `ready/` → `in-progress/` → `review/` → `done/`. Move the file with `git mv`.

- ID prefix `LM-`, three digits, unique across all folders. Epic ranges: EPIC 01 = LM-001…009, EPIC 02 = LM-010…019,
  … EPIC 15 = LM-140…149 (`EPIC n` → `LM-(n-1)0…(n-1)9`).
- File name: `LM-XXX-short-slug.md`, created from `TEMPLATE.md` (skill: `write-ticket`).
- `ready/` means dependencies are done and no product question is open.
- Never move a ticket to `done/` without the Completion evidence section filled in (skill: `verify-feature`).
- Backlog overview, priorities and implementation order: `docs/ROADMAP.md`.
