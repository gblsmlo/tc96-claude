#!/usr/bin/env bash
# Regenerates references/id-map.md: every canonical ID of the REACT, RHF, TSQ and TSR families,
# mapped to the note and section that declare it, its fixed severity and the skill that owns the fix.
# A router, never a copy of the rule.
#
# Severity: the rule's own `Severity` column first; then the table of references/severity.md
# (REACT-PURE/HOOK/CALL blocking, react-js.md § 6.1 high, the rest medium). `critical` reads as high.
# Aliases of react-js.md § 6.2 are left out: a review never cites one.
set -euo pipefail

SKILL="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCS="$(cd "$SKILL/../../docs" && pwd)"
OUT="$SKILL/references/id-map.md"
ID_RE='(REACT|RHF|TSQ|TSR)-[A-Z0-9]+-[0-9]+'

declared() {
  for f in "$DOCS"/react/*.md "$DOCS"/tanstack/*.md; do
    awk -v file="${f#"$DOCS"/}" '
      function trim(s) { gsub(/^ +| +$/, "", s); return s }
      /^## / { h2 = $0; sub(/^## /, "", h2) }
      !/^\|/ { sevcol = 0 }
      /^\|/ {
        n = split($0, c, "|")
        for (i = 2; i < n; i++) if (tolower(trim(c[i])) == "severity") sevcol = i
      }
      match($0, /^(#{2,4} |\| )`(REACT|RHF|TSQ|TSR)-[A-Z0-9]+-[0-9]+`/) {
        id = substr($0, RSTART, RLENGTH); sub(/^(#{2,4} |\| )`/, "", id); sub(/`$/, "", id)
        rank = ($0 ~ /^#/) ? 0 : (($0 ~ /MUST|NEVER/) ? (file ~ /react-js\.md$/ ? 2 : 1) : 3)
        sev = ""
        if ($0 ~ /^\|/ && sevcol > 0) { n = split($0, c, "|"); if (sevcol < n) sev = tolower(trim(c[sevcol])) }
        printf "%s\t%d\t%s\t%s\t%s\n", id, rank, file, (h2 == "" ? "-" : h2), sev
      }' "$f"
  done
}

aliases="$(awk '/^### 6\.2/,/^### (Fam|Full families)/' "$DOCS/react/react-js.md" \
  | grep -E '^\|' | awk -F'|' 'NR > 2 { print $4 }' | grep -oE "$ID_RE" | sort -u)"
critical="$(awk '/^### 6\.1/,/^### 6\.2/' "$DOCS/react/react-js.md" | grep -E '^\| `' | grep -oE "^\| \`$ID_RE" | grep -oE "$ID_RE" | sort -u)"

rows="$(declared | sort -t$'\t' -k1,1 -k2,2n)"

{
  echo "---"
  echo "generated-by: skills/react-review/scripts/generate-id-map.sh"
  echo "generated-at: $(date +%F)"
  echo "---"
  echo
  echo "# ID map — where each rule lives, and its fixed severity"
  echo
  echo "> A router, not a copy: it says **where** a rule is declared, how severe it is and who owns the fix, never what the rule says."
  echo "> Severity order and the verdict effect: \`severity.md\`. Regenerate with \`bash skills/react-review/scripts/generate-id-map.sh\`."
  echo "> An ID that is not in this table is undeclared, and a finding that cites it is invalid. Aliases of [React.js](../../../docs/react/react-js.md) § 6.2 are left out on purpose."
  echo
  echo "| ID | Note | Section | Severity | Owner skill |"
  echo "| --- | --- | --- | --- | --- |"
  awk -F'\t' -v aliases="$(tr '\n' ' ' <<<"$aliases")" -v critical="$(tr '\n' ' ' <<<"$critical")" '
    function owner(id, file) {
      if (id ~ /^TSQ-/) return "tanstack-query"
      if (id ~ /^TSR-/) return "tanstack-router"
      if (id ~ /^RHF-/ || id ~ /^REACT-FORM-/) return "react-form"
      if (file ~ /react-best-practices\.md$/) return "react-best-practices"
      if (file ~ /react-bundle\.md$/) return "react-bundle"
      if (file ~ /react-hook-authoring\.md$/) return "react-hook"
      if (file ~ /react-form-authoring\.md$/) return "react-form"
      if (file ~ /feature-based-architecture\.md$/) return "react-structure"
      if (file ~ /react-performance-measurement\.md$/) return "react-audit"
      if (id ~ /^REACT-(HOOK|EFFECT|REF|UTIL)-/) return "react-hook"
      if (id ~ /^REACT-PERF-/) return "react-best-practices"
      return "react-developer"
    }
    function level(s) {
      if (s == "critical") return "high"
      if (s == "blocking" || s == "high" || s == "medium" || s == "low") return s
      return ""
    }
    BEGIN {
      n = split(aliases, a, " "); for (i = 1; i <= n; i++) isalias[a[i]] = 1
      n = split(critical, a, " "); for (i = 1; i <= n; i++) iscrit[a[i]] = 1
    }
    {
      id = $1
      if (id in isalias) next
      if (!(id in first)) { first[id] = 1; order[++k] = id; file[id] = $3; sec[id] = $4 }
      if (!(id in sev) && level($5) != "") sev[id] = level($5)
    }
    END {
      for (i = 1; i <= k; i++) {
        id = order[i]; s = sev[id]
        if (s == "") {
          if (id ~ /^REACT-(PURE|HOOK|CALL)-/) s = "blocking"
          else if (id in iscrit) s = "high"
          else s = "medium"
        }
        note = file[id]; sub(/^.*\//, "", note)
        printf "| `%s` | [%s](../../../docs/%s) | %s | %s | %s |\n", id, note, file[id], sec[id], s, owner(id, file[id])
      }
    }' <<<"$rows"
} > "$OUT"

echo "written: $OUT ($(grep -c '^| `' "$OUT") IDs)"
