#!/usr/bin/env bash
# Checks Build's own output. Usage: bash exit-check.sh <board_id>  (from the repository root)
# One `ok:` or `missing:` line per check; exit 0 when all hold, 1 otherwise.
# The `## Tasks` table is read by its header: a `Status` column, an `Evidence` column and an
# `Agent` column (names matched case-insensitively). A builder row is one whose Agent is not
# qa-test-builder and whose Agent names a builder or the designer.
set -uo pipefail

ID="${1:?usage: exit-check.sh <board_id>}"
case "$ID" in
  */* | .* | *..*) echo "error: invalid board id: $ID" >&2; exit 2 ;;
esac

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "error: not a git repository" >&2; exit 2; }
if [ "$ROOT" != "$(pwd -P)" ]; then
  echo "error: run from the repository root ($ROOT), not $(pwd -P)" >&2
  exit 2
fi

RUN=".specs/$ID"
fail=0
check() {
  if [ "$1" = ok ]; then echo "ok: $2"; else echo "missing: $2"; fail=1; fi
}

rows=""
if [ -f "$RUN/run.md" ]; then
  rows="$(awk -F'|' '
    function trim(s) { gsub(/^[ \t`]+|[ \t`]+$/, "", s); return s }
    /^## Tasks[[:space:]]*$/ { in_s = 1; hdr = 0; next }
    /^## / { in_s = 0 }
    !in_s || !/^\|/ { next }
    !hdr {
      for (i = 2; i < NF; i++) {
        h = tolower(trim($i))
        if (h == "status") st = i
        else if (h == "evidence") ev = i
        else if (h == "agent") ag = i
      }
      hdr = 1; next
    }
    /^\|[ \t:-]+\|[ \t|:-]*$/ { next }
    {
      if (!st || !ev || !ag) { print "NOCOLS"; exit }
      a = tolower(trim($ag))
      if (a ~ /builder/ && a !~ /qa-test-builder/ || a ~ /ui-ux-designer/)
        print trim($st) "\t" trim($ev) "\t" trim($2)
    }' "$RUN/run.md")"
fi

if [ -z "$rows" ]; then
  check missing "builder task rows in $RUN/run.md ## Tasks"
elif [ "$rows" = NOCOLS ]; then
  check missing "$RUN/run.md ## Tasks header has Status, Evidence and Agent columns"
else
  while IFS=$'\t' read -r status evidence task; do
    sha="$(printf '%s' "$evidence" | grep -oE '[0-9a-f]{7,40}' | head -n1 || true)"
    if [ "$status" != in_review ]; then
      check missing "task $task is in_review (is '$status')"
    elif [ -z "$sha" ]; then
      check missing "task $task has a commit in its evidence"
    elif git merge-base --is-ancestor "$sha" "refs/heads/$ID" 2>/dev/null; then
      check ok "task $task in_review, commit $sha is on $ID"
    else
      check missing "task $task commit $sha is on $ID"
    fi
  done <<< "$rows"
fi

QA="$ID-qa"
if git show-ref --verify --quiet "refs/heads/$QA"; then
  base="$(git merge-base "refs/heads/$QA" "refs/heads/$ID" 2>/dev/null || true)"
  n=0
  [ -n "$base" ] && n="$(git rev-list --count "$base..refs/heads/$QA")"
  if [ "$n" -ge 1 ]; then check ok "branch $QA has $n commit(s) after its base"; else check missing "branch $QA has a commit after its base"; fi
else
  check missing "branch $QA exists"
fi

if [ -f "$RUN/scorecard.md" ] && grep -qE '^## Build[[:space:]]*$' "$RUN/scorecard.md"; then
  check ok "$RUN/scorecard.md has ## Build"
else
  check missing "$RUN/scorecard.md has ## Build"
fi

exit "$fail"
