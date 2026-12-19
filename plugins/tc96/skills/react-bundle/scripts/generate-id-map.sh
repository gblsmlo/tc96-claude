#!/usr/bin/env bash
# Regenerates references/id-map.md: every REACT-BUNDLE-* plus each existing ID the skill or the
# note cites, mapped to the file and section that declares it. A router, never a copy of the rule.
# Declaration: a table row starting with the ID, or a heading starting with it. The first match wins,
# headings before rows.
set -euo pipefail

SKILL="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCS="$(cd "$SKILL/../../docs" && pwd)"
OUT="$SKILL/references/id-map.md"
SOURCES=("$DOCS/react/react-bundle.md" "$SKILL/SKILL.md" "$SKILL/references/precedence.md" "$SKILL/references/bridges.md")

declared() {
  for f in "$DOCS"/react/*.md "$DOCS"/tanstack/*.md; do
    awk -v file="${f#"$DOCS"/}" '
      /^## / { h2 = $0; sub(/^## /, "", h2) }
      match($0, /^(#{2,4} |\| )`(REACT|TSR|TSQ)-[A-Z0-9]+-[0-9]+`/) {
        id = $0; sub(/^(#{2,4} |\| )`/, "", id); sub(/`.*/, "", id)
        rank = ($0 ~ /^#/) ? 0 : (($0 ~ /MUST|NEVER/) ? (file ~ /react-js\.md$/ ? 2 : 1) : 3)
        printf "%s\t%d\t%s\t%s\n", id, rank, file, (h2 == "" ? "-" : h2)
      }' "$f"
  done
}

severities() {
  awk -F'|' '/^\| `REACT-BUNDLE-[0-9]+`/ {
    id = $2; gsub(/[ `]/, "", id); s = $(NF - 1); gsub(/ /, "", s)
    print id "\t" s
  }' "$DOCS/react/react-bundle.md"
}

cited="$(grep -ohE '(REACT|TSR|TSQ)-[A-Z0-9]+-[0-9]+' "${SOURCES[@]}" | sort -u)"

{
  echo "---"
  echo "generated-by: skills/react-bundle/scripts/generate-id-map.sh"
  echo "description: Where each REACT-BUNDLE-* rule and the rules cited with it are declared: ID to note, section and severity. A router, never a copy."
  echo "generated-at: $(date +%F)"
  echo "---"
  echo
  echo "# ID map \`REACT-BUNDLE-*\` — where each rule this skill cites lives"
  echo
  echo "Regenerate with \`bash skills/react-bundle/scripts/generate-id-map.sh\`."
  echo
  echo "| ID | Declared in | Section | Severity |"
  echo "| --- | --- | --- | --- |"
  declared | sort -t$'\t' -k1,1 -k2,2n | awk -F'\t' -v sevfile=<(severities) '
    BEGIN { while ((getline line < sevfile) > 0) { split(line, a, "\t"); sev[a[1]] = a[2] } }
    NR == FNR { want[$1] = 1; next }
    ($1 in want) && !seen[$1]++ {
      printf "| `%s` | [%s](../../../docs/%s) | %s | %s |\n", $1, $3, $3, $4, ($1 in sev ? sev[$1] : "—")
    }' <(printf '%s\n' "$cited") -
} > "$OUT"

echo "written: $OUT ($(grep -c '^| `' "$OUT") IDs)"
