#!/usr/bin/env bash
# Checks that Plan left what Build needs. Usage: bash entry-check.sh <board_id>  (from the repository root)
# One `ok:` or `missing:` line per check; exit 0 when all hold, 1 otherwise.
set -uo pipefail

ID="${1:?usage: entry-check.sh <board_id>}"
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
has_heading() { [ -f "$1" ] && grep -qE "^## $2\$" "$1"; }

WT=".claude/worktrees/$ID"
if [ -d "$WT" ] && [ "$(git -C "$WT" branch --show-current 2>/dev/null)" = "$ID" ]; then
  check ok "worktree $WT on branch $ID"
else
  check missing "worktree $WT on branch $ID"
fi

for h in Design Tasks; do
  if has_heading "$RUN/plan.md" "$h"; then check ok "$RUN/plan.md has ## $h"; else check missing "$RUN/plan.md has ## $h"; fi
done

if [ -f "$RUN/run.md" ] && awk '
  /^## Tasks[[:space:]]*$/ { in_s = 1; next }
  /^## / { in_s = 0 }
  in_s && /^\|/ { rows++ }
  END { exit !(rows >= 2) }' "$RUN/run.md"; then
  check ok "$RUN/run.md has a ## Tasks table"
else
  check missing "$RUN/run.md has a ## Tasks table"
fi

if [ -f "$RUN/scorecard.md" ] && awk '
  /^## Plan[[:space:]]*$/ { in_s = 1; next }
  /^## / { in_s = 0 }
  in_s && /^- Result:[[:space:]]*pass[[:space:]]*$/ { found = 1 }
  END { exit !found }' "$RUN/scorecard.md"; then
  check ok "$RUN/scorecard.md ## Plan says Result: pass"
else
  check missing "$RUN/scorecard.md ## Plan says Result: pass"
fi

exit "$fail"
