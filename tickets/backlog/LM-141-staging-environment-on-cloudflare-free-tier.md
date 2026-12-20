# LM-141 — Staging environment on Cloudflare free tier

| Field | Value |
|---|---|
| Ticket ID | LM-141 |
| Epic | EPIC 15 — Testing and Release |
| Priority | P1 |
| Size | M |
| Status | backlog |
| Recommended agents | devops-engineer |
| Parallel with | — |

## Objective
A shared staging Worker + D1 for pilot testers.

## Background
Requires Cloudflare account actions by the user.

## Scope
- wrangler env `staging`, D1 database, secrets via `wrangler secret put`
- Manual deploy command (no auto-deploy)

## Out of scope
- Production

## Dependencies
- LM-130

## Acceptance criteria
- [ ] Staging /health ok
- [ ] Secrets set by the user, never in repo
- [ ] AI_PROVIDER and limits documented for staging

## Technical requirements
- User approves every remote action

## Testing requirements
- `wrangler deploy --env staging (user-run)`

## Expected files
- `apps/api/wrangler.jsonc`
- `docs/TESTING.md`

## Risks
- Accidental paid usage (keep limits low)

## Completion evidence
_Not started._
