# Handoff

_Last updated: 2026-12-20 by Claude Code._ Written so an agent with no earlier context can continue. Keep it short and current.

## Start here
1. Read `AGENTS.md` (rules), then `apps/api/AGENTS.md` or `apps/mobile/AGENTS.md` for the side you work on.
2. **Nothing has ever been committed.** The working tree is the only copy: no `git clean`, `reset`, `checkout` or `stash`,
   and no worktrees until a first commit exists. Commit, push, deploy and paid calls each need the user's explicit approval.
3. Run the checks under "Verification" before changing anything, so you know your starting point.

## State
42 of 53 tickets are done. The vertical slice works end to end with the mock AI: silent sign-in → Khmer voice → preview →
confirm → daily total → spoken reply. The API also has wallets, categories, transactions, transfers, budgets, savings goals,
analytics, receipts, export and account deletion. The app has screens for these (transfers only through the assistant) plus an
offline cache and outbox. Evidence is in each file in `tickets/done/`.

## Next work that needs nothing from the user
None. LM-130 passed its independent review on 2026-12-20. Everything left waits for the user (below).

## Waiting for the user
| Ticket | Where | Needed |
|---|---|---|
| LM-004 | review | OK to commit (includes `android/` and `ios/`) |
| LM-007 | review | A GitHub remote and OK to push, for the first CI run |
| LM-111 | review | Retention period, signed URLs or not. The consent switch in the app is also not built |
| LM-052, then LM-062, LM-072, LM-112 | ready / backlog | Gemini key and OK for paid calls |
| LM-014 | backlog | Choice of production sign-in |
| LM-141, then LM-142 | backlog | OK to deploy to Cloudflare |
| LM-143 | backlog | A test with real Khmer users (also needs LM-142) |

## Verification (2026-12-19)
| Check | Command | Result |
|---|---|---|
| API | `pnpm check` | PASS: 331 tests, 21 files (2026-12-20) |
| App | `cd apps/mobile && flutter analyze && flutter test` | PASS: no issues, 77 tests |
| End to end | `scripts/e2e.sh` (start the emulator first: `flutter emulators --launch luymate_pixel`) | PASS (mock AI; microphone and player faked) |
| Reviews (security LM-130, mobile) | 2 rounds each, then a third independent review of both | Final independent review PASS (2026-12-20) |
| Real Gemini, iOS, GitHub CI, real camera | — | NOT VERIFIED |

## Traps that already cost time
- **Riverpod reuses a `Notifier` after `invalidate`,** and its `ref` then points to the new session. In async methods keep
  `final r = ref;` and test `r.mounted` after every await, or an old answer overwrites new data.
- **zsh does not split `$VAR` into words:** use an array, or a loop/command silently runs on one long string.
- **Material widgets:** import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`. In tests use
  `appLocalizationsDelegates` from `lib/app/app.dart`, not `AppLocalizations.localizationsDelegates`.
- **Riverpod 3 retries failed providers by itself.** Tests that expect an error need `retry: (_, _) => null`.
- **Flutter tests:** use `pumpWith` / `memoryDb()` from `test/support/harness.dart`; overriding a provider twice throws.
  `pageBack()` looks for the English "Back", so tap `ថយក្រោយ` instead.
- **Any write that changes money** must call `invalidateMoneyViews` (`lib/app/refresh.dart`), or screens show old totals.
- **Drizzle + D1:** `db.run(sql…)` with parameters fails inside `db.batch`. Use `insert().select()` with every column in schema
  order. D1 allows 100 bound parameters per statement.
- **Server 500 right after pulling in a new migration:** the local database is behind; run `pnpm --filter @luymate/api db:migrate:local`.
- **Stopping `wrangler dev`:** killing the `pnpm` process leaves `workerd` on the port. Check with `lsof -i :8787`.
- **Two agents at once:** never run the API tests or `scripts/e2e.sh` while another agent edits `apps/api`.

## Agent discovery validation
| Tool | Evidence | Result |
|---|---|---|
| Claude Code 2.1.331 | `claude -p … --output-format stream-json` init event: 10/10 project agents, 16/16 project skills | PASS |
| Claude Code | Nested `apps/api/CLAUDE.md` → `@AGENTS.md` loaded the scoped file in-session | PASS (root `CLAUDE.md` uses the same import; loads at next session start) |
| Codex CLI 0.178.0-alpha.5 | `codex debug prompt-input`: root + `apps/api` `AGENTS.md` included; 16/16 skills from `LuyMate/.agents/skills` | PASS |
| Codex custom agents | Same command: `spawn_agent` roles list shows only personal `~/.codex/agents`; project `.codex/agents/*.toml` not listed (also with a one-off trust override). TOML parses and matches the working personal-agent format. | NOT VERIFIED: likely needs the project trusted in Codex (accept the trust prompt when running `codex` in this folder), then re-check |

## Local files that git ignores
`apps/api/.dev.vars` (random local JWT secret; never print it) and `apps/mobile/android/local.properties`.
