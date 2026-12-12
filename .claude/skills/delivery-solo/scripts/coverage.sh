#!/usr/bin/env bash
# Checks that the contract's rows and its checks cover each other: every row id of the `## Rows` tables
# appears as `[R<m>]` in a `- C<n>` line under `## Checks`, every check cites an existing row, and no
# check id repeats.
# Usage: bash coverage.sh <contract.md>
# Exit 0: covered. Exit 1: gaps, one per line ("uncovered: R<m>", "orphan: C<n> -> R<m>", "duplicate: C<n>").
# Exit 2: unreadable input, no `## Rows` table, or no `## Checks` section.
set -euo pipefail

CONTRACT="${1:?usage: coverage.sh <contract.md>}"
[ -f "$CONTRACT" ] && [ -r "$CONTRACT" ] || { echo "error: no file $CONTRACT" >&2; exit 2; }

awk -F'|' '
  function clean(s) { gsub(/[`*]/, "", s); gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
  /^## / {
    section = $0; sub(/^## +/, "", section); sub(/[ \t]+$/, "", section)
    if (section == "Checks") has_checks = 1
    next
  }
  section == "Rows" && /^\|/ {
    first = clean($2)
    if (first ~ /^R[0-9]+$/ && !(first in rows)) { rows[first] = 1; order[++n] = first }
    next
  }
  section == "Checks" && /^- C[0-9]+([ \t]|$)/ {
    line = $0
    cid = line; sub(/^- /, "", cid); sub(/[^C0-9].*$/, "", cid)
    nchecks++
    ids[nchecks] = cid
    refs[nchecks] = ""
    if (match(line, /\[[^]]*\]/)) refs[nchecks] = substr(line, RSTART + 1, RLENGTH - 2)
  }
  END {
    if (!n) { print "error: no `## Rows` table with R<m> rows" > "/dev/stderr"; exit 2 }
    if (!has_checks) { print "error: no `## Checks` section" > "/dev/stderr"; exit 2 }
    for (i = 1; i <= nchecks; i++) {
      if (ids[i] in seen) { print "duplicate: " ids[i]; bad = 1 }
      seen[ids[i]] = 1
      m = split(refs[i], parts, /[,; \t]+/)
      hit = 0
      for (k = 1; k <= m; k++) {
        p = clean(parts[k])
        if (p == "") continue
        hit = 1
        if (p in rows) cited[p] = 1; else { print "orphan: " ids[i] " -> " p; bad = 1 }
      }
      if (!hit) { print "orphan: " ids[i] " -> (none)"; bad = 1 }
    }
    for (j = 1; j <= n; j++) if (!(order[j] in cited)) { print "uncovered: " order[j]; bad = 1 }
    exit bad ? 1 : 0
  }
' "$CONTRACT"
