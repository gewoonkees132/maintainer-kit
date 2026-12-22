# Setup

Once for the kit, then once per repository. The commands use the GitHub CLI signed in as you. `OWNER` is the account that holds maintainer-kit, `R` the repository (owner/name), and `main` its default branch.

## The kit
1. Run the check's tests: `bash check/test.sh`. They need bash and git 2.40 or later, and no network.
2. Commit this folder, create the public repository and push: `git add -A && git commit -m "First version" && gh repo create OWNER/maintainer-kit --public --source . --push`.
3. Note the commit (`git rev-parse HEAD`): each repository pins its check to a kit commit.
4. Schedule the weekly kit task as `LOOP.md` describes, once the first repository runs.

## Each repository

### 1. Prerequisites
- A public repository, or a private one on GitHub Pro, Team or Enterprise Cloud: rulesets, deployment branch rules and environment secrets need it there.
- The Claude GitHub App installed on the repository, with Claude Code on the web connected to GitHub through it. Don't use `/web-setup`: it gives cloud sessions your own token, and the app's narrower permissions are part of the design (runs can't change variables or rulesets).
- CI on pull requests and on pushes to `main` that runs tests (coverage may not drop), a format check, lint, and an architecture check: allowed imports between modules, no import cycles, a complexity limit per function, with today's violations in a baseline file that may only shrink. Give each job a unique name. Give no job that runs the pull request's code `checks: write` or `statuses: write`.
- A year-long token from your Claude subscription: `claude setup-token`.

### 2. Add the template
Copy `template/` into the repository root, then edit:
- `.github/workflows/maintainer.yml`: replace `OWNER`, three times.
- `.maintainer/fence`: add this repository's one-way doors (data migrations, auth and permissions, secret handling, payments, deploy and infra config, public API contracts).
- `.maintainer/size`: say what isn't production code. Leave `ceiling 0` for now.
- `ARCHITECTURE.md`: modules, rules and decisions, under 2,000 characters.

Merge it to `main` yourself; there's no ruleset yet.

### 3. Environment and variables
```sh
gh api -X PUT repos/R/environments/maintainer --input - <<'EOF'
{"deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
EOF
gh api repos/R/environments/maintainer/deployment-branch-policies -f name=main -f type=branch
gh secret set CLAUDE_CODE_OAUTH_TOKEN -R R --env maintainer
gh variable set KIT_JUDGE -R R --body <kit commit>
gh variable set MAINTAINER_OPEN -R R --body none
gh variable set BRAKE_RELEASED -R R --body "$(date -u +%FT%TZ)"
```
Move every other secret into an environment limited to `main` the same way: a repository secret reaches any workflow a branch adds.

### 4. Settings and labels
```sh
gh api -X PATCH repos/R -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
  -F delete_branch_on_merge=true -f squash_merge_commit_title=COMMIT_OR_PR_TITLE -f squash_merge_commit_message=COMMIT_MESSAGES
gh api -X PUT repos/R/actions/permissions/workflow -f default_workflow_permissions=read -F can_approve_pull_request_reviews=false
gh api repos/R/actions/policies --input - <<'EOF'
{"name": "maintainer check", "enforcement": "active",
 "conditions": {"workflow_path": {"include": [".github/workflows/maintainer.yml"], "exclude": []}},
 "rules": [{"type": "restrict_action_events", "parameters": {"allowed_events": ["pull_request_target", "issues"]}}]}
EOF
for label in nightly proposal brake maintainer-log; do gh label create "$label" -R R; done
gh issue create -R R --title "Maintainer log" --label maintainer-log --body "Each night posts a heartbeat here."
```
GitHub blocks `pull_request_target` in public repositories unless an Actions policy allows it. The policy above allows it, with `issues`, for the maintainer workflow only. Without it the check never starts: each run ends in a startup failure, which can't be re-run.

### 5. Test the check
1. Open a pull request that changes one line of production code. The `maintainer` check fails and comments `no ceiling yet: set 'ceiling N'`.
2. Open a pull request that sets `ceiling N` in `.maintainer/size`. The fence fails it, as it should. Approve it with `gh variable set MAINTAINER_OPEN -R R --body <its head commit>`, then re-run its check: a re-run reads the variables anew. Merge it.
3. Edit the first pull request's title to start a fresh run. A re-run won't do: it keeps the default branch as it was when the run started, so it still sees no ceiling. Now the size passes and the review comments. Close the pull request.

### 6. Ruleset
List `maintainer` and each CI job, all with GitHub Actions (app 15368) as their source:
```sh
gh api repos/R/rulesets --input - <<'EOF'
{
  "name": "maintainer",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [],
  "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": 0,
      "dismiss_stale_reviews_on_push": false,
      "require_code_owner_review": false,
      "require_last_push_approval": false,
      "required_review_thread_resolution": false,
      "allowed_merge_methods": ["squash"]}},
    {"type": "required_status_checks", "parameters": {
      "strict_required_status_checks_policy": false,
      "required_status_checks": [
        {"context": "maintainer", "integration_id": 15368},
        {"context": "<CI job>", "integration_id": 15368}]}}
  ]
}
EOF
```
Nobody bypasses it, you included: nights act as you.

### 7. Check app attribution
Start a Claude Code session on the web on R and ask it to open an issue titled "attribution test" with `gh api`. Then `gh api repos/R/issues/<n> --jq .performed_via_github_app.slug` must print the app's name. If it prints nothing, stop: the check can't tell a night's issues and pull requests from yours. Close the issue.

### 8. Schedule the night
Add a scheduled task in Claude Code on the web:
- Repository: R only. Not maintainer-kit: nights read it but must not be able to change it.
- Prompt: `Fetch https://raw.githubusercontent.com/OWNER/maintainer-kit/main/NIGHT.md with curl and follow it. Fetch other kit files from the same folder.`
- Model Opus 5.6, effort max. Environment variable `CLAUDE_CODE_EFFORT_LEVEL=max`. Network access: the default list, which includes raw.githubusercontent.com. No connectors.
- Schedule: daily, at a quiet hour.

With extra usage off, a night that runs out of usage stops early; the missing heartbeat shows it.
