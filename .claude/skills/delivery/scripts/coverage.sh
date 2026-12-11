#!/usr/bin/env bash
# Checks that the test plan and acceptance.md cover each other: every acceptance.md row is the
# origin of at least one scenario, and every scenario's origin is an acceptance.md row.
# Usage: bash coverage.sh <acceptance.md> <test-cases/<area>/<feature>.md>
# Exit 0: covered. Exit 1: gaps, one per line ("uncovered: <row>", "orphan: <scenario> -> <origin>").
# Exit 2: a file is missing, or the test plan has no Origin (or Origem) column.
set -euo pipefail

ACCEPTANCE="${1:?usage: coverage.sh <acceptance.md> <test plan file>}"
PLAN="${2:?usage: coverage.sh <acceptance.md> <test plan file>}"
[ -f "$ACCEPTANCE" ] || { echo "error: no file $ACCEPTANCE" >&2; exit 2; }
[ -f "$PLAN" ] || { echo "error: no file $PLAN" >&2; exit 2; }

awk -F'|' '
  function clean(s) { gsub(/[`*]/, "", s); gsub(/^[ \t]+|[ \t]+$/, "", s); sub(/^#/, "", s); return s }
  # acceptance.md: the first cell of each body row is the row id (`#` column).
  FNR == NR {
    if ($0 !~ /^\|/) { in_table = 0; next }
    first = clean($2)
    if (!in_table) { in_table = 1; next }          # header row
    if (first ~ /^-+$/ || first == "") next          # separator
    rows[first] = 1; order[++n] = first
    next
  }
  # test plan: find the Origin column in a header, then read the rows under it.
  {
    if ($0 !~ /^\|/) { col = 0; next }
    if (!col) {
      for (i = 2; i < NF; i++) { h = tolower(clean($i)); if (h == "origin" || h == "origem") col = i }
      if (col) { found = 1; idcol = 2 }
      next
    }
    id = clean($idcol)
    if (id ~ /^-+$/ || id == "") next
    origin = clean($col)
    m = split(origin, parts, /[,;[:space:]]+/)
    hit = 0
    for (k = 1; k <= m; k++) { p = clean(parts[k]); if (p in rows) { cited[p] = 1; hit = 1 } }
    if (!hit) { print "orphan: " id " -> " (origin == "" ? "(empty)" : origin); bad = 1 }
  }
  END {
    if (!found) { print "error: no Origin or Origem column in the test plan" > "/dev/stderr"; exit 2 }
    for (j = 1; j <= n; j++) if (!(order[j] in cited)) { print "uncovered: " order[j]; bad = 1 }
    exit bad ? 1 : 0
  }
' "$ACCEPTANCE" "$PLAN"
