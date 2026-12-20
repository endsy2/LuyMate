# LM-130 — Security review of the vertical slice

| Field | Value |
|---|---|
| Ticket ID | LM-130 |
| Epic | EPIC 14 — Security and Privacy |
| Priority | P0 |
| Size | S |
| Status | review |
| Recommended agents | security-reviewer, code-reviewer |
| Parallel with | — |

## Objective
Independent review of auth, assistant, voice upload and confirm before the milestone demo.

## Background
Required gate for Milestone 1.

## Scope
- Review per `security-review` skill
- Fix confirmed findings (by implementers)

## Out of scope
- Pen test

## Dependencies
- LM-010
- LM-060
- LM-070
- LM-080

## Acceptance criteria
- [x] Review report PASS (or all confirmed findings fixed with tests)
- [x] Cross-user tests exist for every slice endpoint

## Technical requirements
- —

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `docs/KNOWN_ISSUES.md`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Review report PASS, or all confirmed findings fixed with tests | Two security-reviewer rounds, both FAIL; every medium finding is now fixed with a test (below). The last fix (N1) was made after the final round, so it has **no independent review** | MET; reviewer PASS 2026-12-20 |
| Cross-user tests exist for every slice endpoint | Round 2 reviewer: criterion met. Missing ones (voice, receipt, monthly, compare, PUT /budgets) added in `apps/api/test/security-review.test.ts` | MET |

| Finding | Fix | Proof |
|---|---|---|
| M1 text/voice accepted a model-made amount | `intent.service.ts`, `follow-up.service.ts`: ask (MISSING_AMOUNT) | reverting fails 2 tests |
| M2 edit racing a confirm could mix draft versions | `assistant_drafts.version` (migration 0010), guarded INSERT … SELECT, `409 DRAFT_CHANGED` | removing the guards fails the race test |
| N1 (round 2) M1 fix dropped the amount cross-check | restored for every input kind | reverting fails 2 tests |
| L1 deletion vs. late upload, L2 JSON body limit, L4 PNG signature | fixed | tests in the same file |
| L3/N2 outbox during account deletion | suspended, resumed if deletion fails | `apps/mobile/test/features/review_fixes_test.dart` |
| L3 unencrypted cache, L5 public docs, N3 orphaned image | accepted for the prototype | KI-13, KI-14, KI-19 |

Checks (2026-12-19): `pnpm check` PASS (289 tests, 21 files); `flutter test` PASS (72); `scripts/e2e.sh` PASS.

### Third review, by a reviewer new to the code (2026-12-19): FAIL, all findings fixed
| Finding | Fix | Proof |
|---|---|---|
| S1 the AI could quote part of a number ("5000" of "15000") and it was accepted | `findMoneySpan` (whole numbers only) in `khmer-number.ts` | 8 tests fail without it |
| S2 a contradicting AI amount was hidden behind "which currency?" | compared before the currency is settled | 3 tests fail without it |
| S3 usage row kept a deleted user's id; S4 malformed JSON gave 500 | `usage.service.ts`, `app.ts` | one test each |
| A1 refresh mid-load kept stale history (same flaw in the chat) | captured `ref`, flag reset | fails without it |
| A2 closing while stopping/cancelling the mic threw; A3/A4 deletion edge cases | `voice_input_button.dart`, `settings_screen.dart` | one test each |

Checks on this code: `pnpm check` PASS (319), `flutter test` PASS (77), `scripts/e2e.sh` PASS. Re-check by the reviewer: pending.

### Re-check (2026-12-20): FAIL, findings fixed, second re-check pending
| Finding | Fix | Proof |
|---|---|---|
| N2 "2 ដុល្លារ និងកន្លះ" quoted as "2 ដុល្លារ" ($2) | `HALF_NEXT` accepts "និង" before កន្លះ | test fails without it |
| F1 tens ranges "ម្ភៃសាមសិបពាន់" (20–30 thousand) accepted as 30,000 | `isRange` in `findMoneySpan` | node probe accepted it before; 2 tests |
| F2 digit ranges "2-3 ដុល្លារ", "5000-6000 រៀល" | span next to `N-` / `-N` is rejected | node probe accepted it before; 3 tests |
| N1 "ពីរបីពាន់" | already fixed (parse is ambiguous, span rejected) | test added |

Checks: `pnpm check` PASS (331); `flutter analyze` no issues; `flutter test` PASS (77). Reviewer read `history_controller.dart` (no issue) but did
NOT review `assistant_controller.dart`, `voice_input_button.dart`, `settings_screen.dart`. N3–N7 were never written down; this re-check stands in for them.

### Final independent review (2026-12-20): PASS
A new reviewer read the server fix and `assistant_controller.dart`, `voice_input_button.dart` and `settings_screen.dart`. It found
no critical, high or medium issues. It made two low notes, both fail-safe:
- L1: a left-end quote such as "ពីរ" from "ពីរបីពាន់រៀល" still asks, because it has no currency. "ពីររៀល" is rejected (checked with a node probe).
- L2: "ពីរ បីពាន់រៀល" (two items, 3,000 riel) asks when it does not need to. Accepted.

Both acceptance criteria are now MET, with the reviewer's PASS.
