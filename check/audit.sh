#!/usr/bin/env bash
# Audit of merges into the default branch: did the maintainer check really pass?
# Read-only. Run by the check's brake and by every night (NIGHT.md, step 2).
#   bash audit.sh <owner/repo> [since: UTC time like 2026-01-31T09:00:00Z; default 8 days ago]
# Prints one line per finding, then "audited <n> merges since <time>":
#   setup <problem>              the ruleset doesn't require maintainer from GitHub Actions
#   breach <commit> #<pr> <why>  a merge whose maintainer check was faked or never passed
#   red <commit>                 the newest commit on the default branch has failed checks
set -euo pipefail
shopt -s inherit_errexit
repo=$1
since=${2:-$(date -u -d '8 days ago' +%FT%TZ)}
TAB=$'\t'
api() { local out; out=$(gh api "$@") || return 1; [ -z "$out" ] || printf '%s\n' "$out"; }
branch=$(api "repos/$repo" --jq .default_branch)

# The ruleset must require the check "maintainer" from GitHub Actions (app 15368).
# Merges from before that ruleset existed were never checked and aren't judged.
rules=$(api "repos/$repo/rules/branches/$branch" --jq '.[] | select(.type == "required_status_checks") | .ruleset_id as $id | .parameters.required_status_checks[] | "\(.context)\t\(.integration_id // "any")\t\($id)"')
ruleset=$(awk -F'\t' '$1 == "maintainer" && $2 == "15368" { print $3; exit }' <<< "$rules")
floor=
if [ -z "$ruleset" ]; then
  echo "setup the ruleset on $branch must require the check maintainer with GitHub Actions as its source"
elif created=$(api "repos/$repo/rulesets/$ruleset" --jq '.created_at // empty') && [ -n "$created" ]; then
  floor=$(date -u -d "$created" +%FT%TZ)
fi
names=$({ cut -f1 <<< "$rules"; echo maintainer; } | sort -u)

log=$(api "repos/$repo/commits?sha=$branch&since=$since&per_page=100" --paginate \
  --jq '.[] | "\(.sha) \(.commit.committer.date) \(.commit.message | gsub("\\s+"; " "))"')
reverted=$(grep -oE 'This reverts commit [0-9a-f]{40}' <<< "$log" | cut -d' ' -f4 | sort -u || true)

declare -A runs
merges=0
while read -r -u 3 sha date _; do
  [ -n "$sha" ] || continue
  [ -z "$floor" ] || [[ ! $date < $floor ]] || continue # before the ruleset
  ! grep -qx "$sha" <<< "$reverted" || continue         # already undone
  prs=$(api "repos/$repo/commits/$sha/pulls" --jq '.[] | select(.merge_commit_sha == "'"$sha"'") | "\(.number) \(.head.sha)"')
  read -r pr head <<< "${prs%%$'\n'*}"
  [ -n "$pr" ] || continue # not merged from a pull request
  merges=$((merges + 1))
  checks=$(api "repos/$repo/commits/$head/check-runs?filter=all&per_page=100" --paginate \
    --jq '.check_runs[] | [.name, (.app.slug // ""), (.conclusion // "pending"), (.check_suite.id | tostring), (.details_url // "")] | @tsv')
  if ! grep -q "^maintainer$TAB" <<< "$checks"; then
    [ -z "$floor" ] || echo "breach $sha #$pr no maintainer check ran on its last commit"
    continue
  fi
  passed=no
  while IFS=$TAB read -r -u 4 name app conclusion suite url; do
    grep -qxF -- "$name" <<< "$names" || continue # only required checks matter
    if [ "$app" != github-actions ]; then
      echo "breach $sha #$pr $name was posted by the app $app"
      continue
    fi
    # A real check run belongs to the check suite of a workflow run on this commit.
    id=$(grep -oE '/actions/runs/[0-9]+' <<< "$url" | cut -d/ -f4 || true)
    run="?$TAB?$TAB?$TAB?"
    if [ -n "$id" ]; then
      [ -n "${runs[$id]:-}" ] || runs[$id]=$(api "repos/$repo/actions/runs/$id" --jq '[.path, .event, (.check_suite_id | tostring), .head_sha] | @tsv') || runs[$id]=$run
      run=${runs[$id]}
    fi
    IFS=$TAB read -r path event run_suite run_head <<< "$run"
    if [ "$run_suite" != "$suite" ] || [ "$run_head" != "$head" ]; then
      echo "breach $sha #$pr $name was not posted by a workflow run on that commit"
    elif [ "$name" = maintainer ]; then
      if [ "$path" != .github/workflows/maintainer.yml ] || [ "$event" != pull_request_target ]; then
        echo "breach $sha #$pr maintainer was posted by $path on $event"
      elif [ "$conclusion" = success ]; then
        passed=yes
      fi
    fi
  done 4<<< "$checks"
  [ "$passed" = yes ] || echo "breach $sha #$pr the maintainer check never passed on its last commit"
done 3<<< "$log"

tip=$(api "repos/$repo/commits/$branch" --jq .sha)
failed=$(api "repos/$repo/commits/$tip/check-runs?per_page=100" \
  --jq '[.check_runs[] | select(.conclusion == "failure" or .conclusion == "timed_out" or .conclusion == "startup_failure")] | length')
state=$(api "repos/$repo/commits/$tip/status" --jq .state)
if [ "$failed" != 0 ] || [ "$state" = failure ] || [ "$state" = error ]; then echo "red $tip"; fi
echo "audited $merges merges since $since"
