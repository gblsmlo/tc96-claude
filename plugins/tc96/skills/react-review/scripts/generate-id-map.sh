#!/usr/bin/env bash
# Regenerates references/id-map.md: every canonical ID of the REACT, RHF, TSQ and TSR families,
# mapped to the note and section that declare it, its fixed severity and the skill that owns the fix.
# A router, never a copy of the rule.
#
# Severity: the rule's own `Severity` column first; then the table of references/severity.md
# (REACT-PURE/HOOK/CALL blocking, react-js.md § 6.1 high, the rest medium). `critical` reads as high.
# Aliases of react-js.md § 6.2 are left out: a review never cites one.
#
# An RHF ID the `react-hook-form` skill owns (front matter `id` or `aliases` of its
# references/rules/*.md) maps to that rule file, owned by `react-hook-form`; only the RHF IDs
# no rule file holds (the bridge rules) map to a note.
set -euo pipefail

SKILL="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCS="$(cd "$SKILL/../../docs" && pwd)"
OUT="$SKILL/references/id-map.md"
RHF_RULES="$(cd "$SKILL/../react-hook-form/references/rules" && pwd)"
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

# One row per id and alias of the react-hook-form rule files, ranked before any note (-1).
# The file field carries `rule:<name>`; the section says `Rule` or which ID holds the rule now.
owned() {
  for f in "$RHF_RULES"/*.md; do
    awk -v name="${f##*/}" '
      NR == 1 && $0 == "---" { fm = 1; next }
      fm && $0 == "---" { exit }
      fm && /^id: / { id = $2 }
      fm && /^aliases: *\[/ { s = $0; sub(/^aliases: *\[/, "", s); sub(/\].*$/, "", s); gsub(/ /, "", s); al = s }
      fm && inlist && /^ *- / { s = $0; sub(/^ *- */, "", s); al = al (al == "" ? "" : ",") s; next }
      fm && /^aliases: *$/ { inlist = 1; next }
      fm && !/^ *- / { inlist = 0 }
      END {
        if (id == "") exit
        printf "%s\t-1\trule:%s\tRule\t\n", id, name
        n = split(al, a, ",")
        for (i = 1; i <= n; i++) if (a[i] != "") printf "%s\t-1\trule:%s\talias of `%s`\t\n", a[i], name, id
      }' "$f"
  done
}

aliases="$(awk '/^### 6\.2/,/^### (Fam|Full families)/' "$DOCS/react/react-js.md" \
  | grep -E '^\|' | awk -F'|' 'NR > 2 { print $4 }' | grep -oE "$ID_RE" | sort -u)"
critical="$(awk '/^### 6\.1/,/^### 6\.2/' "$DOCS/react/react-js.md" | grep -E '^\| `' | grep -oE "^\| \`$ID_RE" | grep -oE "$ID_RE" | sort -u)"

rows="$({ declared; owned; } | sort -t$'\t' -k1,1 -k2,2n)"

{
  echo "---"
  echo "generated-by: skills/react-review/scripts/generate-id-map.sh"
  echo "description: Where each rule is declared, its fixed severity and the owner of the fix. A router, never a copy of the rule."
  echo "generated-at: $(date +%F)"
  echo "---"
  echo
  echo "# ID map — where each rule lives, and its fixed severity"
  echo
  echo "Severity order and the verdict effect: \`severity.md\`. Regenerate with \`bash skills/react-review/scripts/generate-id-map.sh\`."
  echo "The \`RHF-*\` rows point at the rule file of the \`react-hook-form\` skill that holds the \`id\` or \`aliases\` in its front matter; an alias row names the ID that holds the rule now. Only \`RHF-BRIDGE-01\`, \`-02\`, \`-04\` and \`-05\`, which no rule file holds, point at a note. react-review has no probe section for TanStack Form, so no \`TSF-*\` row is listed."
  echo "An ID that is not in this table is undeclared, and a finding that cites it is invalid. Aliases of [React.js](../../../docs/react/react-js.md) § 6.2 are left out on purpose."
  echo
  echo "| ID | Note | Section | Severity | Owner skill |"
  echo "| --- | --- | --- | --- | --- |"
  awk -F'\t' -v aliases="$(tr '\n' ' ' <<<"$aliases")" -v critical="$(tr '\n' ' ' <<<"$critical")" '
    function owner(id, file) {
      if (file ~ /^rule:/) return "react-hook-form"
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
        if (note ~ /^rule:/) {
          sub(/^rule:/, "", note)
          printf "| `%s` | [%s](../../react-hook-form/references/rules/%s) | %s | %s | %s |\n", id, note, note, sec[id], s, owner(id, file[id])
        } else {
          printf "| `%s` | [%s](../../../docs/%s) | %s | %s | %s |\n", id, note, file[id], sec[id], s, owner(id, file[id])
        }
      }
    }' <<<"$rows"
} > "$OUT"

echo "written: $OUT ($(grep -c '^| `' "$OUT") IDs)"
