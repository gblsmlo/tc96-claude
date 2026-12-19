#!/usr/bin/env bash
# Regenerates references/id-map.md: every ID the skill and its note cite, plus every REACT-BP-*,
# mapped to the note and section that declares it. A router, never a copy of the rule text.
#
# Declaration priority when an ID shows up in several places:
#   0  its own heading
#   1  table row with MUST/NEVER in a satellite
#   2  table row with MUST/NEVER in the React.js hub
#   3  any other table row
set -euo pipefail

SKILL="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCS="$(cd "$SKILL/../../docs" && pwd)"
NOTE="$DOCS/react/react-best-practices.md"
OUT="$SKILL/references/id-map.md"
ID_RE='(REACT|TSQ)-[A-Z0-9]+-[0-9]+'

cited() {
  { grep -ohE "$ID_RE" "$NOTE" "$SKILL/SKILL.md" "$SKILL"/references/{conflicts,composition,bridges}.md
    grep -ohE '`REACT-BP-[0-9]+`' "$NOTE" | tr -d '`'; } | sort -u
}

declarations() {
  for f in "$DOCS"/react/*.md "$DOCS"/tanstack/*.md; do
    dir="$(basename "$(dirname "$f")")"
    base="$(basename "$f" .md)"
    awk -v sat="$dir/$base" -v hub="react/react-js" '
      /^## / { h2 = $0; sub(/^## /, "", h2) }
      /^#{2,4} / { h = $0; sub(/^#+ /, "", h) }
      {
        if (match($0, /(REACT|TSQ)-[A-Z0-9]+-[0-9]+/) == 0) next
        id = substr($0, RSTART, RLENGTH)
        rank = -1
        if ($0 ~ /^#{2,4} `(REACT|TSQ)-[A-Z0-9]+-[0-9]+`/) rank = 0
        else if ($0 ~ /^\| `(REACT|TSQ)-[A-Z0-9]+-[0-9]+`/) {
          if ($0 ~ /MUST|NEVER/) rank = (sat == hub ? 2 : 1)
          else rank = 3
        }
        if (rank < 0) next
        sev = "-"
        if (id ~ /^REACT-BP-/ && rank > 0) {
          n = split($0, cell, "|"); s = cell[n - 1]; gsub(/ /, "", s)
          if (s ~ /^(blocking|high|medium|low)$/) sev = s
        }
        printf "%s\t%d\t%s\t%s\t%s\n", id, rank, sat, (rank == 3 ? h : h2), sev
      }
    ' "$f"
  done
}

title_of() {
  awk '/^title: / { print substr($0, 8); exit }' "$DOCS/$1.md"
}

DECL="$(declarations | sort -t$'\t' -k1,1 -k2,2n | awk -F'\t' '!seen[$1]++')"
IDS="$(cited)"

{
  echo "---"
  echo "generated-by: .claude/skills/react-best-practices/scripts/generate-id-map.sh"
  echo "description: Where each rule this skill cites is declared: ID to note and section. A router, never a copy of the rule."
  echo "generated-at: $(date +%F)"
  echo "---"
  echo
  echo "# ID map: where each rule this skill cites lives"
  echo
  echo "Regenerate with \`bash .claude/skills/react-best-practices/scripts/generate-id-map.sh\`."
  echo
  echo "## Aliases: never cite one"
  echo
  echo "From [React.js](../../../docs/react/react-js.md) § 6.2. Cite the canonical ID; an alias in a finding is an invalid finding."
  echo
  awk '/^### 6\.2/,/^### (Fam|Full families)/' "$DOCS/react/react-js.md" | grep -E '^\|' || true
  echo
  echo "## Index"
  echo
  echo "| ID | Note | Section | Severity |"
  echo "| --- | --- | --- | --- |"
  while IFS= read -r id; do
    row="$(awk -F'\t' -v id="$id" '$1 == id { print; exit }' <<<"$DECL")"
    if [ -z "$row" ]; then
      printf '| `%s` | NOT DECLARED | — | — |\n' "$id"
      continue
    fi
    IFS=$'\t' read -r _ _ sat sec sev <<<"$row"
    printf '| `%s` | [%s](../../../docs/%s.md) | %s | %s |\n' "$id" "$(title_of "$sat")" "$sat" "${sec:-—}" "${sev/#-/—}"
  done <<<"$IDS"
} > "$OUT"

echo "written: $OUT ($(grep -c '^| `' "$OUT") IDs, $(grep -c 'NOT DECLARED' "$OUT") undeclared)"
