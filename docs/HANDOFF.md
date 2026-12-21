# Handoff

_Last updated: 2026-12-21 by Claude Code._ Written so an agent with no earlier context can continue. Keep it short and current.

## Start here
1. Read `AGENTS.md` (rules), then `apps/api/AGENTS.md` or `apps/mobile/AGENTS.md` for the side you work on.
2. Code is on GitHub: https://github.com/endsy2/LuyMate (public). Branch rules in `docs/BRANCHING.md`: work on a feature branch
   from `development`; `main` is production and changes only by pull request; `sandbox` is for experiments. Push, deploy and paid
   calls each need the user's explicit approval.
3. Run the checks under "Verification" before changing anything, so you know your starting point.

## Creative redesign (committed and pushed in `6b23751`)
- What: a Khmer-textile look for every app screen, plus a bottom bar with a centre mic. Spec:
  `docs/superpowers/specs/2026-12-20-creative-redesign-design.md`. Plan and results:
  `docs/superpowers/plans/2026-12-20-creative-redesign.md`. Shared pieces are in `lib/core/ui/` and `lib/core/theme/palette.dart`.
- Before the polish (2026-12-20): `flutter test` passed 110 tests and `scripts/e2e.sh` passed. Two independent reviews (code and
  design) failed first; all 8 important findings were fixed, each with a test that failed first.
- Screenshots of all 12 screens in light and dark: start the emulator, then from `apps/mobile` run
  `SHOT_DIR=<dir> flutter drive --driver test_driver/integration_test.dart --target integration_test/screenshots_test.dart -d emulator-5554`.
- All polish items are done (2026-12-21), each with a test that fails without it (`test/features/screens/polish_test.dart`,
  `test/core/friendly_date_test.dart`, assistant tests): wallet line and Discard on the draft receipt, friendly dates
  (`lib/core/dates/friendly_date.dart`), labelled day totals, server line only when offline, no "add savings" on finished goals,
  archived wallets as a solid slate card, still waveform and bar pill under reduce motion, kbach weave in the app bar of History
  and pushed screens (`lib/core/ui/ornament_app_bar.dart`). Screenshots of all 24 screens were checked by eye.
- Checks on that code: `flutter analyze` clean, `flutter test` 119 PASS, `pnpm check` 361 PASS, `scripts/e2e.sh` PASS.
- Not done: no independent design review of these polish changes; Next: a ui-ux review of the screenshots if wanted.

## State
44 of 53 tickets are done. The vertical slice works end to end with the mock AI: silent sign-in → Khmer voice → preview →
confirm → daily total → spoken reply. The API also has wallets, categories, transactions, transfers, budgets, savings goals,
analytics, receipts, export and account deletion. The app has screens for these (transfers only through the assistant) plus an
offline cache and outbox. Evidence is in each file in `tickets/done/`.

## Next work that needs nothing from the user
None. LM-130 passed its independent review on 2026-12-20. Everything left waits for the user (below).

## Waiting for the user
| Ticket | Where | Needed |
|---|---|---|
| LM-052, then LM-062, LM-072, LM-112 | ready / backlog | OK for paid calls given; needs `GEMINI_API_KEY` in `apps/api/.dev.vars` |
| LM-014 | backlog | Phone + SMS OTP chosen (D-010); needs an SMS provider and cost approval, and an OK to build it |
| LM-141, then LM-142 | backlog | Deploy on hold: the user wants to review first |
| LM-143 | backlog | A test with real Khmer users (also needs LM-142) |

## Verification (2026-12-19)
| Check | Command | Result |
|---|---|---|
| API | `pnpm check` | PASS: 361 tests, 22 files (2026-12-21) |
| App | `cd apps/mobile && flutter analyze && flutter test` | PASS: no issues, 119 tests (2026-12-21, redesign branch) |
| End to end | `scripts/e2e.sh` (start the emulator first: `flutter emulators --launch luymate_pixel`) | PASS (mock AI; microphone and player faked) |
| Reviews (security LM-130, mobile) | 2 rounds each, then a third independent review of both | Final independent review PASS (2026-12-20) |
| GitHub CI | push to `main` | PASS (run 50761871651, 2026-12-21) |
| Real Gemini, iOS, real camera | — | NOT VERIFIED |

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

## Money-span hardening (2026-12-21, uncommitted)
Extra rules in `apps/api/src/lib/khmer-number.ts` and `apps/api/test/money-span.test.ts`: the AI's quoted amount may not cut a
Khmer or English word or a currency word, and a generated test quotes every piece of ~150 amounts (10,000+ cases) and must never
preview a wrong amount. Each rule fails a test when removed. Not reviewed by anyone else.
