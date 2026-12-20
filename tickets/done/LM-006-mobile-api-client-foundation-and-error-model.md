# LM-006 — Mobile API client foundation and error model

| Field | Value |
|---|---|
| Ticket ID | LM-006 |
| Epic | EPIC 01 — Project Foundation |
| Priority | P0 |
| Size | M |
| Status | done |
| Recommended agents | flutter-engineer |
| Parallel with | LM-005 |

## Objective
Typed API access with consistent error handling so features can call the backend safely.

## Background
Only a raw Dio provider exists.

## Scope
- `ApiException` mapping of `{error:{code,message}}` and network errors
- Freezed models for AssistantResponse, Draft, ConfirmResult
- build_runner setup

## Out of scope
- Auth/token refresh (LM-011)

## Dependencies
- LM-004

## Acceptance criteria
- [x] `AssistantResponse.fromJson` parses the documented example from API_CONTRACTS.md (unit test)
- [x] Error codes `AI_UNAVAILABLE`, `AI_QUOTA_EXHAUSTED`, `UNAUTHENTICATED` map to typed exceptions (unit test)
- [x] Timeouts surface as a typed network error

## Technical requirements
- Money fields stay `int` minor units
- No `double` money fields
- Khmer: User-facing error messages via ARB keys (km + en).

## Testing requirements
- `cd apps/mobile && flutter analyze && flutter test`
- dart run build_runner build --delete-conflicting-outputs

## Expected files
- `apps/mobile/lib/core/network/**`
- `apps/mobile/lib/features/assistant/data/models/**`
- `apps/mobile/test/core/network_test.dart`

## Risks
- Generated code churn

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| `AssistantResponse.fromJson` parses the documented example | `test/core/network_test.dart` "parses the documented example" (also round-trips `toJson`) | MET |
| `AI_UNAVAILABLE`, `AI_QUOTA_EXHAUSTED`, `UNAUTHENTICATED` → typed exceptions | test "server error codes map to typed exceptions" (`AiUnavailableException`, `AiQuotaException`, `UnauthenticatedException`; unknown → `ServerException` with code) | MET |
| Timeouts → typed network error | test "timeouts and connection failures are typed network errors" (`NetworkException(timeout: true/false)`) | MET |
| Money stays `int` minor units | `DraftTransaction.amountMinor` is `int`; `money` getter returns `Money` | MET |
| Error messages via ARB (km + en) | 9 `error*` keys in both ARB files; `apiErrorText` never shows the server's English message (test) | MET |

Files: `lib/core/network/api_exception.dart` (sealed `ApiException`, `guardApi`, `apiErrorText`),
`lib/features/assistant/data/models/assistant_models.dart` (+ generated `.freezed.dart`/`.g.dart`), `build.yaml`
(`explicit_to_json`), ARB files, `test/core/network_test.dart`.
Checks: `dart run build_runner build --delete-conflicting-outputs` PASS; `flutter analyze` PASS (no issues);
`flutter test` PASS (8/8). Generated files are kept in the repo so CI needs no build_runner step.
