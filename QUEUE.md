# Queue

## Owner notes
Only the owner writes here. The loop reads these and never edits them.

## Open
- Verify, on the first repository, that `performed_via_github_app` is set on the issues, comments and pull requests a cloud session makes (SETUP.md, step 7). Without it a night's issue looks like the owner's, and the size gate and the review trust it.
- Verify that re-running the maintainer check picks up a new `MAINTAINER_OPEN`. If it doesn't, README.md should say to edit the pull request's title instead.
- Verify that the GitHub Actions token can read the ruleset (`GET repos/R/rulesets/<id>`). Without it the check's audit can't tell merges from before setup apart, and skips any merge that has no maintainer check run.
