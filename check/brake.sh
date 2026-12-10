#!/usr/bin/env bash
# Gate: the brake. Fails while the default branch is red. Trips after two reverts within
# 7 days, a recent merge whose maintainer check was faked or never passed (audit.sh), or
# any issue labeled brake, and then stays on until the owner sets BRAKE_RELEASED to a
# later time. A trip opens an issue that mentions the owner (ALERT): GitHub doesn't
# notify you of your own actions, and nights act as you.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

released=${BRAKE_RELEASED:-}
if ! [[ $released =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$ ]]; then
  result brake fail "set the variable BRAKE_RELEASED to a UTC time such as 2026-01-31T09:00:00Z"
  exit 1
fi
later() { if [[ $1 > $2 ]]; then echo "$1"; else echo "$2"; fi; }
week=$(later "$(date -u -d '7 days ago' +%FT%TZ)" "$released")
recent=$(later "$(date -u -d '2 days ago' +%FT%TZ)" "$released")

why=()
reverts=$(api "repos/$REPO/commits?sha=$DEFAULT_SHA&since=$week&per_page=100" --paginate \
  --jq '.[] | select(.commit.message | test("^Revert \"|This reverts commit [0-9a-f]{40}")) | .sha' | wc -l)
((reverts < 2)) || why+=("$reverts reverts since $week")
labeled=$(api "repos/$REPO/issues?labels=brake&state=all&since=$released&per_page=100" \
  --jq '[.[] | select(.created_at > "'"$released"'") | "#\(.number)"] | join(" ")')
# A label removed since still counts: the events record it.
[ -n "$labeled" ] || labeled=$(api "repos/$REPO/issues/events?per_page=100" \
  --jq '[.[] | select(.event == "labeled" and .label.name == "brake" and .created_at > "'"$released"'") | "#\(.issue.number)"] | unique | join(" ")')
[ -z "$labeled" ] || why+=("labeled brake: $labeled")
audit=$(bash "$(dirname "$0")/audit.sh" "$REPO" "$recent")
while read -r line; do why+=("$line"); done < <(grep '^breach ' <<< "$audit" || true)

if ((${#why[@]})); then
  open=$(api "repos/$REPO/issues?labels=brake&state=open&per_page=1" --jq length)
  if [ "$open" = 0 ]; then
    printf -v body '%s the brake is on: nightly pull requests stop merging.\n\n%s\n\nFix the cause, close this issue, then release the brake:\n\n    gh variable set BRAKE_RELEASED -R %s --body "$(date -u +%%FT%%TZ)"\n' \
      "${ALERT:-}" "$(printf -- '- %s\n' "${why[@]}")" "$REPO"
    api "repos/$REPO/issues" -f title="Brake on" -f body="$body" -f "labels[]=brake" > /dev/null
  fi
  reasons=$(printf '%s; ' "${why[@]}")
  result brake fail "on: ${reasons%; }"
  exit 1
fi
if grep -q '^red ' <<< "$audit"; then
  result brake fail "the default branch is red: merges wait until it is green"
  exit 1
fi
result brake pass "off"
