# Queue

## Owner notes
Only the owner writes here. The loop reads these and never edits them.

## Open
- Ten bugs the nights found wait for you: Vasecreator#88, #89, #93 to #96 and #100 to #103. GitHub doesn't notify you of them, because nights act as you. No night may fix them: an issue made through an app can't unlock growth, and nobody asked for the change. To have one fixed, file it again under your own login, as you did with #22 and #25 (now #67 and #68). Consider letting a label that a maintainer adds without an app count as filing it (`linked_issues` in check/lib.sh): an issue's events record the app.
- An issue too big for one pull request can't be built in parts. A part that says `Closes #<n>` does less than its issue asks (REVIEW.md, rule 1), and a part that doesn't say it may not add code. Vasecreator#67 and #68 are that big, and the design of #68 already lists its parts in build order: file one issue per part.
- Every night on Vasecreator since 2026-12-24 ran twice: the heartbeats come around 23:30 and again around 03:00 UTC. The first run opens the three pull requests a night may have, so the second opens none: it compares the app before and after them, and files the bugs it finds. Keep the second schedule only if you want that: it costs a full run.
- Ifc_Sql_Mcp isn't attached to the weekly task, so the loop can't see it. If a night maintains it, add it to the task.
- Merge [#2](https://github.com/gewoonkees132/maintainer-kit/pull/2) if you agree: LOOP.md then sends the loop to the failed reviews that the check's comment no longer shows.
- check/audit.sh calls the default branch red when any check run on its newest commit failed, also one no ruleset requires. On Ifc_Sql_Mcp each commit to main gets five such runs, from two Pages workflows. If one fails, the brake stops every merge, and if a re-run doesn't help, a night may revert a good merge (NIGHT.md, step 2). Consider counting only the required checks (`names` in audit.sh).
- A pull request from a fork can't pass, even with the owner's approval: actions/checkout v7 refuses a fork's commit under `pull_request_target` without `allow-unsafe-pr-checkout: true`, so the job fails before the check runs. run.sh never reads a fork's code, so the template could skip that step for forks.

## Done
- 2026-12-27, Vasecreator: `performed_via_github_app` is set on everything the nights made there, 15 pull requests, 11 issues and 9 heartbeats. So the size gate and the review don't take a night's issue for the owner's. Step 7 of SETUP.md stays, to show the same for each new repository.
- 2026-12-10, Ifc_Sql_Mcp: re-running the maintainer check picks up a new `MAINTAINER_OPEN`, so README.md stands. A re-run keeps the default branch's commit from the first run, though, so it misses a ceiling merged since: SETUP.md step 5.3 now starts a fresh run instead.
- 2026-12-10, Ifc_Sql_Mcp: the GitHub Actions token reads the ruleset. The check's first run after setup audited with it and printed no error, and on a public repository both `rules/branches/<branch>` and `rulesets/<id>` answer even without a token. `created_at` comes back in UTC or with an offset; audit.sh converts both.
