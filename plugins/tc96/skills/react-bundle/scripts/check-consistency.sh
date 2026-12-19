#!/usr/bin/env bash
# Fails when the skill or the note: cites an ID no note under .claude/docs declares, cites an alias
# listed in react-js.md § 6.2, or declares a REACT-BUNDLE-* in more than one file.
set -uo pipefail

SKILL="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLAUDE="$(cd "$SKILL/../.." && pwd)"
DOCS="$CLAUDE/docs"
NOTE="$DOCS/react/react-bundle.md"
CHECKED=("$NOTE" "$SKILL/SKILL.md" "$SKILL"/references/precedence.md "$SKILL"/references/bridges.md "$SKILL"/references/id-map.md)
fail=0

ID_RE='(REACT|TSR|TSQ)-[A-Z0-9]+-[0-9]+'
DECL_RE="^(#{2,4} |\\| )\`$ID_RE\`"

declared="$(grep -rhE "$DECL_RE" "$DOCS" | grep -oE "$ID_RE" | sort -u)"
aliases="$(awk '/^### 6\.2/,/^### (Fam|Full families)/' "$DOCS/react/react-js.md" \
  | grep -E '^\|' | awk -F'|' 'NR > 2 { print $4 }' | grep -oE "$ID_RE" | sort -u)"

for f in "${CHECKED[@]}"; do
  [ -f "$f" ] || { echo "FAIL missing file: $f"; fail=1; continue; }
  rel="${f#"$CLAUDE"/}"
  while IFS=: read -r line id; do
    if grep -qx "$id" <<<"$aliases"; then
      echo "FAIL $rel:$line cites alias $id (cite the canonical ID, react-js.md § 6.2)"; fail=1
    elif ! grep -qx "$id" <<<"$declared"; then
      echo "FAIL $rel:$line cites undeclared $id"; fail=1
    fi
  done < <(grep -noE "$ID_RE" "$f")
done

ruling_files() {
  grep -rlE "^(#{2,4} \`$1\`|\| \`$1\`.*(MUST|NEVER))" "$DOCS" "$SKILL" --include='*.md' | grep -v '/references/id-map.md$' | sort -u
}
while IFS= read -r id; do
  files="$(ruling_files "$id")"
  if [ "$(wc -l <<<"$files")" -gt 1 ]; then
    echo "FAIL $id declared in more than one file:"; sed 's/^/     /' <<<"$files"; fail=1
  fi
done < <(grep -rhoE '^(#{2,4} |\| )`REACT-BUNDLE-[0-9]+`' "$DOCS" "$SKILL" --include='*.md' | grep -oE 'REACT-BUNDLE-[0-9]+' | sort -u)

if [ "$fail" -eq 0 ]; then
  n="$(grep -ohE "$ID_RE" "${CHECKED[@]}" | sort -u | wc -l)"
  echo "OK: $n distinct IDs cited, all declared, no alias, no duplicate REACT-BUNDLE-* declaration"
fi
exit "$fail"
