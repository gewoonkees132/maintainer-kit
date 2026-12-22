# Shared by the check scripts: source it, don't run it.
# Needs REPO (owner/repo), PR, HEAD_SHA, DEFAULT_SHA, DEFAULT_BRANCH, REPO_DIR (a full
# clone holding both commits), WORK (a scratch folder) and gh signed in (GH_TOKEN).

shopt -s inherit_errexit
export GIT_LFS_SKIP_SMUDGE=1 # count and diff LFS pointers; never download
TAB=$'\t'
AS_OF= # only review.sh --input sets it: show issues as they were just before this UTC time

# api: gh api, printing nothing when the call fails (gh prints error bodies to stdout).
api() { local out; out=$(gh api "$@") || return 1; [ -z "$out" ] || printf '%s\n' "$out"; }
g() { git -C "$REPO_DIR" -c core.quotePath=false "$@"; }

# result <gate> <pass|fail|skip> <detail>
result() { printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "${RESULTS:-$WORK/results}"; }

# config <path>: a file from the default branch, never from the pull request, without
# comments and blank lines.
config() {
  g show "$DEFAULT_SHA:$1" | tr -d '\r' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^#/d' -e '/^$/d'
}

merge_base() { g merge-base "$DEFAULT_SHA" "$HEAD_SHA"; }

# approved: the owner listed this exact commit in the variable MAINTAINER_OPEN.
approved() { [[ " $(tr ',;\n' '   ' <<< "${MAINTAINER_OPEN:-}") " == *" $HEAD_SHA "* ]]; }

# jq: a maintainer's item comes from an owner, member or collaborator acting without an
# app. Nights act as the owner through the Claude GitHub App, so their items don't count.
DEFS='def maintainer: (.author_association | . == "OWNER" or . == "MEMBER" or . == "COLLABORATOR") and .performed_via_github_app == null; '

# linked_issues: "<number> maintainer|other" for each issue the pull request's body
# closes with a keyword. "maintainer" means open and opened by a maintainer.
linked_issues() {
  local n out last open='.state == "open"'
  if [ ! -e "$WORK/issues" ]; then
    for n in $(api "repos/$REPO/pulls/$PR" --jq '.body // ""' | grep -oiE '(close[sd]?|fix(e[sd])?|resolve[sd]?):?[[:space:]]+#[0-9]+' | grep -oE '[0-9]+$' | sort -un | head -n 5); do
      if [ -n "$AS_OF" ]; then # open then: it existed, and wasn't last closed before that time
        last=$(api "repos/$REPO/issues/$n/events?per_page=100" --paginate --jq '.[] | select((.event == "closed" or .event == "reopened") and .created_at < "'"$AS_OF"'") | .event' | tail -n 1) || return 1
        open=false
        [ "$last" = closed ] || open=".created_at < \"$AS_OF\""
      fi
      if out=$(api "repos/$REPO/issues/$n" --jq "$DEFS"'select(.pull_request == null) | "\(.number) \(if '"$open"' and maintainer then "maintainer" else "other" end)"'); then
        [ -z "$out" ] || echo "$out"
      fi
    done > "$WORK/issues"
  fi
  cat "$WORK/issues"
}

# nightly_revert: when this pull request is a single commit that exactly reverts the
# squash merge of a pull request opened through an app (a night's), print that pull
# request's number.
nightly_revert() {
  local target tree pr slug
  [ "$(g rev-list --count "$DEFAULT_SHA..$HEAD_SHA")" = 1 ] || return 1
  [ "$(g rev-list --no-walk --parents "$HEAD_SHA" | wc -w)" = 2 ] || return 1
  g merge-base --is-ancestor "$HEAD_SHA^" "$DEFAULT_SHA" || return 1
  target=$(g log -1 --format=%B "$HEAD_SHA" | grep -oE 'This reverts commit [0-9a-f]{40}' | head -n 1 | cut -d' ' -f4) || return 1
  [ -n "$target" ] && g merge-base --is-ancestor "$target" "$DEFAULT_SHA" || return 1
  [ "$(g rev-list --no-walk --parents "$target" | wc -w)" = 2 ] || return 1
  # Revert the target onto this commit's parent; the result must be exactly this commit.
  tree=$(g merge-tree --write-tree --merge-base="$target" "$HEAD_SHA^" "$target^") || return 1
  [ "$tree" = "$(g rev-parse "$HEAD_SHA^{tree}")" ] || return 1
  pr=$(api "repos/$REPO/commits/$target/pulls" --jq '.[] | select(.merge_commit_sha == "'"$target"'" and .base.ref == "'"$DEFAULT_BRANCH"'") | .number') || return 1
  pr=${pr%%$'\n'*}
  [[ $pr =~ ^[0-9]+$ ]] || return 1
  slug=$(api "repos/$REPO/issues/$pr" --jq '.performed_via_github_app.slug // empty') || return 1
  [ -n "$slug" ] || return 1
  echo "$pr"
}
