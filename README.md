# maintainer-kit

Unattended Claude Code runs that maintain your repositories every night like a good maintainer: they close the issues you open, keep the architecture sound, and shrink the code instead of growing it. Nobody reviews what merges. A required check decides, and a brake stops everything when something goes wrong.

## How it works
- **Night.** A cloud scheduled task per repository fetches `NIGHT.md` from this repository and follows it. It audits recent merges, finishes its open pull requests, opens up to three small ones, merges what passes, and posts a heartbeat.
- **Maintainer check.** One required check (`template/.github/workflows/maintainer.yml`) runs this kit's `check/` scripts, at a commit you pin, on every pull request into the default branch:
  - *fence*: paths in `.maintainer/fence` change only with your approval: CI, the check's own rules, dependencies, one-way doors;
  - *size*: production code may grow only in a pull request that closes an issue a maintainer opened, and never past your ceiling;
  - *brake*: merges wait while the default branch is red. They stop, until you release them, after two reverts in a week, a merge whose check was faked or failed, or an issue labeled `brake`;
  - *review*: two fresh reviews by Claude Opus 5.6 at max effort, with no tools, judge the diff against `REVIEW.md`, the linked issues and `ARCHITECTURE.md`. Both must pass. They never see the pull request's description.
- **Kit loop.** A weekly task reads what happened on GitHub and improves `NIGHT.md`. Changes to the review wait until you move the pin.

Goals, in order: trustworthy, leaner, issues closed, cost. See `CONSTITUTION.md`.

## Your controls
Actions variables, which nights can't change:

| Variable | What it does |
|---|---|
| `KIT_JUDGE` | the kit commit the check runs; move it to adopt a new review |
| `MAINTAINER_OPEN` | head commits you approve; they pass the check (fenced work, forks, a review you overrule) |
| `BRAKE_RELEASED` | when you last released the brake; set it to now to release |

## Everyday use
- **Ask for work:** open an issue. Only issues that you or your collaborators open can make the code grow.
- **Approve a pull request:** `gh variable set MAINTAINER_OPEN -R <repo> --body <head commit>`, then re-run its check. The next night merges it, or merge it yourself.
- **Release the brake:** fix the cause, close the `brake` issues, then `gh variable set BRAKE_RELEASED -R <repo> --body "$(date -u +%FT%TZ)"`.
- **Raise the ceiling:** change `ceiling` in `.maintainer/size` in a pull request, and approve it.
- **Adopt a new review:** read `QUEUE.md` and `CHANGELOG.md` here, then `gh variable set KIT_JUDGE -R <repo> --body <kit commit>`.
- **Your own pull requests** go through the same check: link an issue (`Closes #n`) when you add code, or approve the commit.
- **Renew the token** yearly: run `claude setup-token` and update the `CLAUDE_CODE_OAUTH_TOKEN` secret.

## Known gaps
- A night could push a workflow that posts a passing check under a required name. The check and every night audit recent merges, then revert such a merge and trip the brake, but only after it has landed.
- A failed review sticks to its commit, but a night can try again with a new commit. The limit of three fix commits is an instruction, not enforced.
- The check can't see who edited an issue, so a misled night could widen a maintainer's issue and then do the wider work.
- The kit is public: its changelog and evals link to your repositories' pull requests (names and numbers, never content).

## Files
| File | What it is |
|---|---|
| `NIGHT.md` | what each night does; read from main |
| `REVIEW.md` | the reviewer's instructions; used at `KIT_JUDGE` |
| `check/` | the maintainer check's scripts and their tests (`bash check/test.sh`); nights also run `audit.sh` |
| `template/` | the files each repository copies |
| `SETUP.md` | setup, once per repository |
| `CONSTITUTION.md` | the kit's rules: goals, budgets, what the loop may change |
| `LOOP.md` | the weekly task that improves the kit |
| `EVALS.md` | past pull requests the reviewer must judge right |
| `CHANGELOG.md` | the weekly scoreboard and changes |
| `QUEUE.md` | owner notes and open items |
