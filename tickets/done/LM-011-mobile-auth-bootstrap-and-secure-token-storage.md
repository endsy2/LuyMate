# LM-011 — Mobile auth bootstrap and secure token storage

| Field | Value |
|---|---|
| Ticket ID | LM-011 |
| Epic | EPIC 02 — Authentication and User Profile |
| Priority | P0 |
| Size | S |
| Status | done |
| Recommended agents | flutter-engineer |
| Parallel with | — |

## Objective
On first launch the app registers silently, stores tokens in secure storage and refreshes them automatically.

## Background
Needed before any authenticated screen.

## Scope
- Generate/persist deviceId
- Register on first launch; refresh on 401 once
- Dio interceptor update

## Out of scope
- Login UI

## Dependencies
- LM-010
- LM-006

## Acceptance criteria
- [x] Fresh install calls register once and stores tokens in flutter_secure_storage (test with fake storage)
- [x] Expired access token triggers one refresh then retries the request
- [x] Refresh failure clears tokens and re-registers

## Technical requirements
- Tokens never logged

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`

## Expected files
- `apps/mobile/lib/core/network/**`
- `apps/mobile/lib/features/auth/**`
- `apps/mobile/test/features/auth/**`

## Risks
- Refresh loops (guard with single-flight)

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Fresh install registers once, tokens in flutter_secure_storage | `test/features/auth/auth_service_test.dart` "fresh install registers once…" (2 concurrent + 1 later request → 1 register; access/refresh in secure storage mock; UUID v4 deviceId; locale km); runtime: emulator → `POST /api/v1/auth/register-device 201` then `GET /api/v1/analytics/daily 200` | MET |
| Expired access token → one refresh, then retry | test "an expired access token triggers one refresh…" (2 concurrent 401s → 1 refresh, both retried 200) | MET |
| Refresh failure clears tokens and re-registers | test "refresh failure clears tokens and registers again with the same deviceId" | MET |
| Tokens never logged | no logging in `auth_service.dart`; Dio has no LogInterceptor | MET |
| No refresh loops | single-flight `_inFlight`; a request is retried at most once (test "…not retried forever": 2 calls) | MET |

Regression proof: removing the single-flight guard fails 2 tests.
Files: `lib/features/auth/data/auth_service.dart` (`AuthService`, `AuthInterceptor`, `uuidV4`), `lib/core/network/api_client.dart`
(auth client + shared Dio with the interceptor), `test/features/auth/auth_service_test.dart`.
Checks: `flutter analyze` PASS; `flutter test` PASS (14/14). Runtime: emulator `luymate_pixel` + `wrangler dev`: silent
registration and an authenticated call succeeded; home showed ១២,០០០ ៛ for the app's own account after pull-to-refresh.
