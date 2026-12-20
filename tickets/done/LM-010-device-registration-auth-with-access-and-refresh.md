# LM-010 — Device registration auth with access and refresh tokens

| Field | Value |
|---|---|
| Ticket ID | LM-010 |
| Epic | EPIC 02 — Authentication and User Profile |
| Priority | P0 |
| Size | M |
| Status | done |
| Recommended agents | backend-engineer, database-engineer, security-reviewer |
| Parallel with | LM-004, LM-080, LM-070 |

## Objective
A new install gets an account and tokens without a password, so the app can call authenticated endpoints.

## Background
Only a local dev-token script exists (KI-04). Production auth is decided later (LM-014).

## Scope
- `POST /api/v1/auth/register-device`, `POST /api/v1/auth/refresh` per API_CONTRACTS.md
- Tables `devices`, `refresh_tokens` (hashed, rotation, reuse detection)
- Access token 1 h, refresh 30 d
- Per-IP/device registration throttle

## Out of scope
- Phone/Google sign-in (LM-014)
- Default wallets (LM-020)

## Dependencies
- None

## Acceptance criteria
- [x] Register returns 201 with access + refresh tokens; access token verifies with `requireAuth`
- [x] Refresh rotates; reusing an old refresh token returns 401 and revokes the family
- [x] Refresh tokens stored only as SHA-256 hashes (test inspects DB)
- [x] Same `deviceId` twice returns the same user
- [x] Validation errors return 400 without echoing input

## Technical requirements
- DB migration via `db:generate`
- No secrets in logs; JWT_SECRET unchanged handling

## Testing requirements
- `pnpm --filter @luymate/api lint && pnpm --filter @luymate/api typecheck && pnpm --filter @luymate/api test`
- Tests: register, refresh, reuse, expiry, invalid input

## Expected files
- `apps/api/src/modules/auth/**`
- `apps/api/src/db/schema.ts`
- `apps/api/migrations/*`
- `apps/api/test/auth.test.ts`
- `docs/api/API_CONTRACTS.md`

## Risks
- Device id spoofing (acceptable for prototype; documented)

## Implementation plan
1. Schema: `devices` (user, SHA-256 of deviceId, HMAC'd IP bucket) and `refresh_tokens` (SHA-256 hash, family, rotation chain); generate migration.
2. `lib/crypto.ts`: SHA-256 hex, HMAC, 256-bit base64url tokens (Web Crypto, no new deps).
3. `modules/auth`: register-device (new user 201 / existing device 200, revokes old device tokens), refresh (conditional rotate; reuse revokes family).
4. Throttles from D1 counts: new devices per IP per hour, token issues per device per hour (config vars).
5. Tests: register, same device, refresh rotation, reuse → family revoked, expiry, hashes only, validation without echo, throttles.

## Completion evidence
| Criterion | Evidence | Status |
|---|---|---|
| Register 201 with tokens; access token passes `requireAuth` | `test/auth.test.ts` "registers a new device"; runtime: register 201 → `/assistant/chat` with issued token 200 | MET |
| Refresh rotates; reuse → 401 + family revoked | tests "rotates refresh tokens", "reuse revokes the family"; runtime: refresh 200, reuse 401 `REFRESH_TOKEN_REUSED` | MET |
| Refresh tokens stored only as SHA-256 hashes | test "stores only hashes" reads `refresh_tokens`/`devices` rows | MET |
| Same `deviceId` returns same user | test "same device returns the same user"; runtime: second register 200, same user | MET |
| Validation 400 without echoing input | 3 validation tests; runtime: `Invalid fields: deviceId` only | MET |

Also: throttles (per-IP /64 bucket for new devices, per-device sign-ins), expired access/refresh tokens, non-access JWT
rejected by `requireAuth`. Migration `0002_auth_devices.sql` generated with `db:generate`.

Checks: `pnpm check` PASS (ai:check, Prettier, lint, typecheck, 133/133 tests).
Security review (security-reviewer): PASS; low findings fixed (IPv6 bucketing, family-based sign-in throttle, atomic
rotation, `typ: access` check). Accepted and logged as KI-11: concurrent re-register can leave two sessions; access
tokens stay valid up to 1 h after revoke; `/refresh` has no throttle (256-bit tokens).
