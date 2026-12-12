#!/usr/bin/env bash
# Entry check of delivery-4-verify. Prints one ok:/missing: line per check; exit 0 when all hold.
# Usage: bash entry-check.sh <board_id>          (from the target repository's root)
# A row of run.md's `## Tasks` is a check task of this stage when one of its cells is `check`;
# every other row is a builder or QA task and needs `in_review` and a commit hash.
set -uo pipefail

ID="${1:?usage: entry-check.sh <board_id>}"
case "$ID" in
  */* | .* | *..*) echo "error: invalid board id: $ID" >&2; exit 2 ;;
esac

RUN=".specs/$ID"
fail=0
ok() { echo "ok: $1"; }
missing() { echo "missing: $1"; fail=1; }

section() { # <file> <heading>
  awk -v h="## $2" '$0 == h { on = 1; next } /^## / { on = 0 } on' "$1" 2>/dev/null
}

for b in "$ID" "$ID-qa"; do
  if git show-ref --verify --quiet "refs/heads/$b"; then ok "branch $b exists"; else missing "branch $b"; fi
done

if [ -f "$RUN/run.md" ] && [ -n "$(section "$RUN/run.md" Tasks)" ]; then
  bad=$(section "$RUN/run.md" Tasks | awk -F'|' '
    /^[[:space:]]*\|/ {
      if ($0 ~ /^[[:space:]]*\|[[:space:]]*:?-+/) next
      rows++
      if (rows == 1) next
      check = 0
      for (i = 2; i < NF; i++) { c = tolower($i); gsub(/^[ \t`]+|[ \t`]+$/, "", c); if (c == "check") check = 1 }
      if (check) next
      if ($0 !~ /in_review/ || $0 !~ /(^|[^0-9a-f])[0-9a-f]{7,40}([^0-9a-f]|$)/) print $0
    }')
  if [ -z "$bad" ]; then ok "run.md ## Tasks: every builder task is in_review with a commit"
  else missing "run.md ## Tasks: tasks not in_review with a commit:"; echo "$bad" | sed 's/^/  /'; fi
else
  missing "run.md ## Tasks table"
fi

if [ -f "$RUN/verification.md" ] && grep -qx '## Verifier' "$RUN/verification.md"; then ok "verification.md has ## Verifier"
else missing "verification.md ## Verifier heading"; fi

if [ -f "$RUN/scorecard.md" ] && section "$RUN/scorecard.md" Build | grep -q '^- Result: pass'; then ok "scorecard.md ## Build: Result: pass"
else missing "scorecard.md ## Build with Result: pass"; fi

exit $fail
