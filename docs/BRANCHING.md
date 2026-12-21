# Branches

Three long-lived branches. GitHub enforces the rules marked **(enforced)**; the rest are agreements.

| Branch | Purpose | Who writes to it | Rules |
|---|---|---|---|
| `main` | **Production only.** What is or will be deployed. | Nobody directly: only a pull request from `development`. | **(enforced)** pull request required; both CI jobs must pass; branch must be up to date; no direct push, force-push or deletion, for admins too. |
| `development` | Daily work and testing. The default branch. | Pull requests from feature branches; small fixes may be pushed directly. | **(enforced)** both CI jobs must pass on pull requests; no force-push or deletion. |
| `sandbox` | Experiments and spikes that may never ship. | Anyone, anything. | None. Never merge `sandbox` into `development` or `main`; copy what works into a feature branch instead. |

CI (`.github/workflows/ci.yml`) runs on every push to the three branches and on pull requests into `main` and `development`.
The two required checks are `API (lint, typecheck, test)` and `Mobile (analyze, test)`.

## Everyday flow
```bash
git switch development && git pull
git switch -c feat/LM-XXX-short-name        # or fix/…, chore/…
# work, run: pnpm check  and  (cd apps/mobile && flutter analyze && flutter test)
git push -u origin feat/LM-XXX-short-name
gh pr create --base development --fill      # CI must pass before merging
```

## Releasing to production
1. On `development`: `pnpm check`, `cd apps/mobile && flutter analyze && flutter test`, `scripts/e2e.sh` all pass.
2. `gh pr create --base main --head development --title "Release YYYY-MM-DD"`, list the tickets in the description.
3. Merge when CI is green. Only then deploy from `main` (deploys still need the user's approval, see AGENTS.md).

## Hotfix
Branch `hotfix/…` from `main`, open a pull request into `main`, then merge `main` back into `development`.

## Experiments
`git switch sandbox`, commit and push freely. To keep something, start a feature branch from `development` and
bring the change over (`git cherry-pick` or by hand).
