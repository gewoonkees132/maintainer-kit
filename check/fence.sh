#!/usr/bin/env bash
# Gate: the fence. Paths listed in .maintainer/fence on the default branch change only
# with the owner's approval (MAINTAINER_OPEN); a night proposes such changes instead.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

if ! conf=$(config .maintainer/fence) || [ -z "$conf" ]; then
  result fence fail "no .maintainer/fence on the default branch: copy it from the kit's template"
  exit 1
fi
mapfile -t specs <<< "$conf"
# --no-renames lists both sides of a move, so nothing leaves the fence unseen.
hits=$(g diff --name-only --no-renames "$(merge_base)" "$HEAD_SHA" -- "${specs[@]}")
if [ -n "$hits" ]; then
  result fence fail "changes $(wc -l <<< "$hits") fenced paths, so it needs the owner's approval: $(head -n 5 <<< "$hits" | paste -sd ' ' -)"
  exit 1
fi
result fence pass "touches no fenced path"
