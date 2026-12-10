#!/usr/bin/env bash
# The maintainer check: the one required check every pull request into the default
# branch must pass. Run by template/.github/workflows/maintainer.yml, which sets the
# environment lib.sh needs plus HEAD_REPO, MAINTAINER_OPEN, BRAKE_RELEASED, ALERT and
# CLAUDE_CODE_OAUTH_TOKEN. Exits non-zero unless the pull request passes.
set -euo pipefail
KIT=$(cd "$(dirname "$0")/.." && pwd)
REPO=$GITHUB_REPOSITORY
REPO_DIR=${REPO_DIR:-$GITHUB_WORKSPACE/repo}
WORK=$(mktemp -d "${RUNNER_TEMP:-/tmp}/maintainer.XXXXXX")
export KIT REPO REPO_DIR WORK
. "$KIT/check/lib.sh"

# gate <name>: run check/<name>.sh. A crash, or a missing result, counts as a fail.
gate() {
  local status=0
  bash "$KIT/check/$1.sh" || status=$?
  if [ "$status" != 0 ] || ! grep -q "^$1$TAB" "$WORK/results"; then
    grep -q "^$1${TAB}fail$TAB" "$WORK/results" || result "$1" fail "crashed: see the job log"
  fi
}

# report: post or update one comment on the pull request, and the job summary. Text from
# the pull request or the reviewer only appears inside code blocks, backticks replaced.
report() {
  local verdict=PASS body=$WORK/report.md ids
  ! grep -q "${TAB}fail$TAB" "$WORK/results" || verdict=FAIL
  {
    echo '<!-- maintainer-check -->'
    echo "### Maintainer check: $verdict"
    echo "Commit $HEAD_SHA, kit $(git -C "$KIT" rev-parse --short HEAD 2> /dev/null || echo unknown)"
    echo
    echo '```text'
    awk -F'\t' '{ printf "%-9s %-5s %s\n", $1, $2, $3 }' "$WORK/results" | tr '`' "'"
    echo '```'
    if [ -s "$WORK/review.txt" ]; then
      printf '\n<details><summary>Review</summary>\n\n```text\n'
      head -n 300 "$WORK/review.txt" | tr '`' "'"
      printf '\n```\n</details>\n'
    fi
  } > "$body"
  [ -z "${GITHUB_STEP_SUMMARY:-}" ] || cat "$body" >> "$GITHUB_STEP_SUMMARY"
  ids=$(api "repos/$REPO/issues/$PR/comments?per_page=100" --paginate --jq '.[] | select(.user.login == "github-actions[bot]" and (.body | startswith("<!-- maintainer-check -->"))) | .id')
  if [ -n "$ids" ]; then
    api -X PATCH "repos/$REPO/issues/comments/${ids%%$'\n'*}" -F "body=@$body" > /dev/null
  else
    api "repos/$REPO/issues/$PR/comments" -F "body=@$body" > /dev/null
  fi
}

touch "$WORK/results"
if approved; then
  result approval pass "the owner approved this commit in MAINTAINER_OPEN"
elif [ "${HEAD_REPO:-}" != "$REPO" ]; then
  result fork fail "a pull request from a fork passes only with the owner's approval"
elif pr=$(nightly_revert); then
  result revert pass "a pure revert of #$pr, a merge made through an app"
else
  for name in fence size brake; do gate "$name"; done
  if grep -q "${TAB}fail$TAB" "$WORK/results"; then
    result review skip "an earlier gate failed"
  else
    gate review
  fi
fi
# The shortcuts above skip the gates, but a tripped brake must still alert the owner.
grep -q "^brake$TAB" "$WORK/results" || RESULTS=$WORK/ignored bash "$KIT/check/brake.sh" || true

cat "$WORK/results"
report || echo "::warning::Couldn't post the report comment"
grep -q "${TAB}pass$TAB" "$WORK/results" && ! grep -q "${TAB}fail$TAB" "$WORK/results"
