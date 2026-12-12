#!/usr/bin/env bash
# Checks that Search left what the Plan needs, by reading the run folder.
# Usage: bash entry-check.sh <board_id>  (from the target repository's root)
# One `ok:` or `missing:` line per check. Exit 0 when all hold, 1 otherwise.
set -u

ID="${1:?usage: entry-check.sh <board_id>}"
case "$ID" in
  */* | .* | *..*) echo "error: invalid board id: $ID" >&2; exit 2 ;;
esac

DIR=".specs/$ID"
fail=0

check() {
  if [ "$1" = 0 ]; then echo "ok: $2"; else echo "missing: $2"; fail=1; fi
}

section() {
  awk -v h="## $2" '
    $0 ~ /^```/ { fence = !fence }
    !fence && $0 ~ /^## / { on = ($0 ~ "^" h "[ \t]*$"); next }
    on
  ' "$1"
}

has_section() { [ -f "$1" ] && grep -Eq "^## $2[[:space:]]*$" "$1"; }

contract_table() {
  awk -F'|' '
    /^\|/ { h = $2; gsub(/[ \t`*]/, "", h); if (h == "#") found = 1; next }
    END { exit found ? 0 : 1 }
  '
}

PLAN="$DIR/plan.md"
VER="$DIR/verification.md"
SCORE="$DIR/scorecard.md"

[ -f "$PLAN" ]; check $? "$PLAN exists"
for s in Context "What exists" Contract; do
  has_section "$PLAN" "$s"; check $? "plan.md has ## $s"
done

if has_section "$PLAN" Contract; then
  section "$PLAN" Contract | grep -E 'Approved:' | grep -viq 'pending'; check $? "plan.md ## Contract has an Approved: line that is not pending"
  section "$PLAN" Contract | contract_table; check $? "plan.md ## Contract has a table whose first column is #"
else
  check 1 "plan.md ## Contract has an Approved: line that is not pending"
  check 1 "plan.md ## Contract has a table whose first column is #"
fi

if has_section "$PLAN" Context; then
  section "$PLAN" Context | grep -Eq 'test-cases'; check $? "plan.md ## Context names the test plan place (test-cases/)"
else
  check 1 "plan.md ## Context names the test plan place (test-cases/)"
fi

has_section "$VER" Search; check $? "verification.md has ## Search"

if has_section "$SCORE" Search; then
  section "$SCORE" Search | grep -Eq 'Result:[[:space:]]*\**[[:space:]]*pass([^A-Za-z]|$)'; check $? "scorecard.md ## Search says Result: pass"
else
  check 1 "scorecard.md ## Search says Result: pass"
fi

exit "$fail"
