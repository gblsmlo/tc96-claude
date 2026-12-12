#!/usr/bin/env bash
# Checks that a sprint's checks and its feature's contract rows cover each other. The feature is the
# `### F<k>` heading of contract.md named by the `# Sprint <NN>: F<k> <name>` line of checks.md (matched
# on the F<k> id; on the name when the title carries no id). Only the `## Checks` and `## Edge cases`
# sections of checks.md are read: the builder's answer may quote check ids.
# Usage: bash coverage.sh <contract.md> <checks.md>
# Exit 0: covered. Exit 1: gaps, one per line ("uncovered: R<m>", "orphan: C<n> -> R<m>", "duplicate: C<n>").
# Exit 2: unreadable input, no `# Sprint` title, no matching feature heading, or a feature with no rows.
set -euo pipefail

CONTRACT="${1:?usage: coverage.sh <contract.md> <checks.md>}"
CHECKS="${2:?usage: coverage.sh <contract.md> <checks.md>}"
[ -f "$CONTRACT" ] && [ -r "$CONTRACT" ] || { echo "error: no file $CONTRACT" >&2; exit 2; }
[ -f "$CHECKS" ] && [ -r "$CHECKS" ] || { echo "error: no file $CHECKS" >&2; exit 2; }

TITLE="$(grep -m1 -E '^# Sprint' "$CHECKS" || true)"
[ -n "$TITLE" ] || { echo "error: no '# Sprint <NN>: <feature>' line in $CHECKS" >&2; exit 2; }
FEATURE="$(printf '%s\n' "$TITLE" | sed -E 's/^# Sprint[^:]*:[[:space:]]*//; s/[*`]//g; s/[[:space:]]+$//')"

awk -F'|' -v feature="$FEATURE" '
  function clean(s) { gsub(/[`*]/, "", s); gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
  function matches(head,   id, name) {
    head = clean(head)
    id = head; sub(/[ \t].*$/, "", id)
    name = head; sub(/^[^ \t]+[ \t]*/, "", name)
    if (fid != "") return id == fid
    return tolower(head) == tolower(feature) || tolower(name) == tolower(feature)
  }
  BEGIN {
    fid = feature; sub(/[ \t].*$/, "", fid)
    if (fid !~ /^F[0-9]+$/) fid = ""
  }
  FNR == NR {
    if ($0 ~ /^# / || $0 ~ /^## /) { in_feature = 0; next }
    if ($0 ~ /^### /) {
      h = $0; sub(/^### +/, "", h)
      in_feature = matches(h)
      if (in_feature) { found = 1 }
      next
    }
    if (!in_feature || $0 !~ /^\|/) next
    first = clean($2)
    if (first ~ /^R[0-9]+$/) { if (!(first in rows)) { rows[first] = 1; order[++n] = first } }
    next
  }
  {
    if ($0 ~ /^## /) { in_checks = ($0 ~ /^## (Checks|Edge cases)[ \t]*$/); next }
    if (!in_checks || $0 !~ /^- C[0-9]+([ \t]|$)/) next
    line = $0
    cid = line; sub(/^- /, "", cid); sub(/[^C0-9].*$/, "", cid)
    if (cid in seen) { print "duplicate: " cid; bad = 1 }
    seen[cid] = 1
    refs = ""
    if (match(line, /\[[^]]*\]/)) refs = substr(line, RSTART + 1, RLENGTH - 2)
    m = split(refs, parts, /[,; \t]+/)
    hit = 0
    for (k = 1; k <= m; k++) {
      p = clean(parts[k])
      if (p == "") continue
      if (p in rows) { cited[p] = 1; hit = 1 } else { print "orphan: " cid " -> " p; bad = 1; hit = 1 }
    }
    if (!hit) { print "orphan: " cid " -> (none)"; bad = 1 }
  }
  END {
    if (!found) { print "error: no `### " feature "` feature heading in the contract" > "/dev/stderr"; exit 2 }
    if (!n) { print "error: the feature has no row table" > "/dev/stderr"; exit 2 }
    for (j = 1; j <= n; j++) if (!(order[j] in cited)) { print "uncovered: " order[j]; bad = 1 }
    exit bad ? 1 : 0
  }
' "$CONTRACT" "$CHECKS"
