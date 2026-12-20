# LM-121 — Offline manual entry outbox with idempotent sync

| Field | Value |
|---|---|
| Ticket ID | LM-121 |
| Epic | EPIC 13 — Offline Support |
| Priority | P2 |
| Size | L |
| Status | done |
| Recommended agents | flutter-engineer, backend-engineer |
| Parallel with | — |

## Objective
Manual entries made offline sync safely later.

## Background
—

## Scope
- Outbox table; clientId-based POST

## Out of scope
- Offline AI

## Dependencies
- LM-120
- LM-030

## Acceptance criteria
- [x] Retried sync never duplicates (clientId)
- [x] Conflicts surfaced to the user

## Technical requirements
- —

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`

## Expected files
- `apps/mobile/lib/core/db/**`

## Risks
- —

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Retried sync never duplicates (clientId) | `offline_test.dart` "retried and concurrent syncs never duplicate" (1 POST, same clientId) | MET |
| Conflicts surfaced to the user | tests "a server refusal is kept as a conflict" + "conflicts and pending entries are shown in history"; 5xx stays waiting (review fix + test) | MET |

Outbox is suspended during account deletion (LM-130 L3, test). Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
