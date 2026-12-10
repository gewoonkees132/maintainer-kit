# Queue

## Owner notes
Only the owner writes here. The loop reads these and never edits them.

## Open
- Verify, on the first repository, that `performed_via_github_app` is set on the issues, comments and pull requests a cloud session makes (SETUP.md, step 7). Without it a night's issue looks like the owner's, and the size gate and the review trust it. So far, on Ifc_Sql_Mcp, every pull request, issue and comment an earlier cloud session made carries `claude`; step 7 itself is still to do.
- check/audit.sh calls the default branch red when any check run on its newest commit failed, also one no ruleset requires. On Ifc_Sql_Mcp each commit to main gets five such runs, from two Pages workflows. If one fails, the brake stops every merge, and if a re-run doesn't help, a night may revert a good merge (NIGHT.md, step 2). Consider counting only the required checks (`names` in audit.sh).
- A pull request from a fork can't pass, even with the owner's approval: actions/checkout v7 refuses a fork's commit under `pull_request_target` without `allow-unsafe-pr-checkout: true`, so the job fails before the check runs. run.sh never reads a fork's code, so the template could skip that step for forks.

## Done
- 2026-12-10, Ifc_Sql_Mcp: re-running the maintainer check picks up a new `MAINTAINER_OPEN`, so README.md stands. A re-run keeps the default branch's commit from the first run, though, so it misses a ceiling merged since: SETUP.md step 5.3 now starts a fresh run instead.
- 2026-12-10, Ifc_Sql_Mcp: the GitHub Actions token reads the ruleset. The check's first run after setup audited with it and printed no error, and on a public repository both `rules/branches/<branch>` and `rulesets/<id>` answer even without a token. `created_at` comes back in UTC or with an offset; audit.sh converts both.
