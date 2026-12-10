#!/usr/bin/env bash
# Gate: size. Production code (lines that aren't blank or comments, counted by cloc in
# the files .maintainer/size selects) may grow only in a pull request that closes an
# open issue a maintainer opened, and never past the ceiling. Shrinking always passes.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

if ! conf=$(config .maintainer/size); then
  result size fail "no .maintainer/size on the default branch: copy it from the kit's template"
  exit 1
fi
ceiling=$(awk '$1 == "ceiling" { print $2 }' <<< "$conf")
specs=()
while read -r kind spec; do
  case $kind in
    count) specs+=("$spec") ;;
    skip) specs+=(":(exclude)$spec") ;;
  esac
done <<< "$conf"
command -v cloc > /dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq cloc; } > /dev/null

# lines <commit>: production code lines at that commit. --skip-uniqueness counts
# duplicated files too: copying code must cost lines.
lines() {
  local dir=$WORK/tree-$1
  [ -d "$dir" ] || g worktree add --quiet --detach "$dir" "$1"
  git -C "$dir" -c core.quotePath=false ls-files -- "${specs[@]}" > "$WORK/files-$1"
  (cd "$dir" && cloc --list-file="$WORK/files-$1" --skip-uniqueness --csv --quiet) |
    awk -F, 'NR > 1 && $2 != "SUM" { n += $5 } END { print n + 0 }'
}

base=$(merge_base)
before=$(lines "$base")
after=$(lines "$HEAD_SHA")
main=$before
[ "$DEFAULT_SHA" = "$base" ] || main=$(lines "$DEFAULT_SHA")
delta=$((after - before))
merged=$((main + delta))
detail=$(printf 'production code %+d lines; the default branch would go from %d to %d, ceiling %s' "$delta" "$main" "$merged" "${ceiling:-unset}")
echo "$detail" > "$WORK/size"

if ! [[ $ceiling =~ ^[1-9][0-9]*$ ]]; then
  result size fail "no ceiling yet: set 'ceiling $main' (today's size) in .maintainer/size"
  exit 1
fi
if ((delta > 0 && merged > ceiling)); then
  result size fail "$detail: over the ceiling"
  exit 1
fi
if ((delta > 0)) && ! linked_issues | grep -q ' maintainer$'; then
  result size fail "$detail: only a pull request that closes an open issue a maintainer opened may add code"
  exit 1
fi
result size pass "$detail"
