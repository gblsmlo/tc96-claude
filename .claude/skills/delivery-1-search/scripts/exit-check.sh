#!/usr/bin/env bash
# Exit check of delivery-1-search: the stage's own output.
# Usage: bash exit-check.sh <board_id>        (from the target repository's root)
# Prints one `ok:` or `missing:` line per check; exit 0 when all hold, 1 otherwise.
set -uo pipefail

RUN_ID="${1:?usage: exit-check.sh <board_id>}"
DIR=".specs/$RUN_ID"
PLAN="$DIR/plan.md"
VERIFICATION="$DIR/verification.md"
SCORECARD="$DIR/scorecard.md"
FAILED=0
ok() { echo "ok: $1"; }
missing() { echo "missing: $1"; FAILED=1; }

# section <file> <heading>: the lines under a `## ` heading, up to the next one.
section() {
  [ -f "$1" ] || return 0
  awk -v h="$2" '
    /^## / { on = ($0 == h); next }
    on { print }
  ' "$1"
}

if [ ! -f "$PLAN" ]; then
  missing "$PLAN does not exist"
else
  for heading in "## Context" "## What exists" "## Contract"; do
    if grep -qxF "$heading" "$PLAN"; then
      ok "plan.md has $heading"
    else
      missing "plan.md has no $heading"
    fi
  done
fi

CONTRACT="$(section "$PLAN" "## Contract")"
APPROVED="$(printf '%s\n' "$CONTRACT" | grep -E '^[[:space:]]*(\*\*)?Approved:' | head -1)"
if [ -z "$APPROVED" ]; then
  missing "## Contract has no Approved: line"
elif printf '%s\n' "$APPROVED" | grep -qi 'pending'; then
  missing "## Contract is not approved yet: $APPROVED"
else
  ok "## Contract has an Approved: line"
fi
if printf '%s\n' "$CONTRACT" | grep -Eq '^\|[[:space:]]*#[[:space:]]*\|'; then
  ok "## Contract has a table whose first header is #"
else
  missing "## Contract has no table whose first header is #"
fi

IDS="$(section "$PLAN" "## What exists" | grep -oE '\(V[0-9]+(, *V[0-9]+)*\)' | grep -oE 'V[0-9]+' | sort -u)"
SEARCH="$(section "$VERIFICATION" "## Search")"
if [ ! -f "$VERIFICATION" ]; then
  missing "$VERIFICATION does not exist"
elif [ -z "$IDS" ]; then
  missing "## What exists cites no (V<n>)"
else
  for id in $IDS; do
    if printf '%s\n' "$SEARCH" | grep -Eq "^### $id([^0-9]|\$)"; then
      ok "$id has an entry under verification.md ## Search"
    else
      missing "$id is cited in ## What exists but has no ### $id under verification.md ## Search"
    fi
  done
fi

if [ -f "$SCORECARD" ] && grep -qxF "## Search" "$SCORECARD"; then
  ok "scorecard.md has ## Search"
else
  missing "scorecard.md has no ## Search"
fi

exit "$FAILED"
