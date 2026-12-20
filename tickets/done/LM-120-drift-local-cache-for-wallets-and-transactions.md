# LM-120 — Drift local cache for wallets and transactions

| Field | Value |
|---|---|
| Ticket ID | LM-120 |
| Epic | EPIC 13 — Offline Support |
| Priority | P1 |
| Size | L |
| Status | done |
| Recommended agents | flutter-engineer, database-engineer |
| Parallel with | — |

## Objective
Recent data is readable offline.

## Background
Drift is a dependency but unused.

## Scope
- Drift schema mirroring wallets/transactions (minor units)
- Sync-on-launch read cache

## Out of scope
- Offline writes (LM-121)

## Dependencies
- LM-032
- LM-022

## Acceptance criteria
- [x] Home and history show cached data in airplane mode (test with in-memory Drift)
- [x] Cache cleared on logout

## Technical requirements
- —

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/core/db/**`

## Risks
- Schema drift between server and client

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Home and history show cached data offline (in-memory Drift) | `apps/mobile/test/features/offline/offline_test.dart` "home and history show cached data in airplane mode" | MET |
| Cache cleared on logout | test "cache and outbox are cleared"; account deletion wipes DB, tokens and in-memory state (`review_fixes_test.dart` HIGH test) | MET |

A cached daily total is only used for the same Phnom Penh day. Cache is unencrypted on the device (prototype; noted in KNOWN_ISSUES). Checks: `flutter analyze` PASS (no issues); `flutter test` PASS (71/71). Independent mobile code review: round 1 FAIL (1 high, 7 medium) → all fixed with regression tests (`apps/mobile/test/features/review_fixes_test.dart`); round 2 FAIL (1 medium: mic not cancelled after dispose) → fixed + test; no third review round (2-round limit).
