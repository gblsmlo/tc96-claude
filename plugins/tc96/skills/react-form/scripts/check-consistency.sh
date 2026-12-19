#!/usr/bin/env bash
# Fails when the skill or its note: cites an ID no note under .claude/docs declares, cites an alias
# from react-js.md § 6.2, or when a REACT-FRM-* is declared more than once.
# references/id-map.md is generated and lists the aliases on purpose, so it is skipped.
set -uo pipefail

SKILL="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCS="$(cd "$SKILL/../../docs" && pwd)"
NOTE="$DOCS/react/react-form-authoring.md"
ID_RE='(REACT|TSQ|RHF)-[A-Z0-9]+-[0-9]+'
DECL_RE='^(\| |#{2,4} )`(REACT|TSQ|RHF)-[A-Z0-9]+-[0-9]+`'

FILES=("$NOTE" "$SKILL/SKILL.md")
while IFS= read -r f; do FILES+=("$f"); done < <(find "$SKILL/references" -name '*.md' ! -name id-map.md | sort)

fail=0
report() { echo "FAIL: $*"; fail=1; }

declared="$(grep -rhE "$DECL_RE" "$DOCS" | grep -oE "$ID_RE" | sort -u)"
# RHF rules now live in the react-hook-form skill, one per file, declared by its `id:` front matter; folded old IDs are its `aliases:`.
declared="$(printf '%s\n%s\n' "$declared" "$(sed -n -e 's/^id: \(RHF-[A-Z0-9]*-[0-9]*\)$/\1/p' -e '/^aliases:/{s/[][,]/ /g;s/^aliases://;s/ \+/\n/g;p}' "$(dirname "$0")/../../react-hook-form/references/rules/"*.md)" | grep . | sort -u)"

aliases="$(awk '/^### 6\.2/,/^### (Fam|Full families)/' "$DOCS/react/react-js.md" \
  | grep -E '^\| ' | awk -F'|' 'NR > 2 { print $4 }' | grep -oE "$ID_RE" | sort -u)"

for f in "${FILES[@]}"; do
  rel="${f#"$SKILL"/}"; rel="${rel#"$DOCS"/}"
  while IFS=: read -r line id; do
    [ "$id" = "REACT-FRM-" ] && continue
    grep -qxF "$id" <<<"$declared" || report "$rel:$line cites $id, which no note in .claude/docs declares"
    [ -n "$aliases" ] && grep -qxF "$id" <<<"$aliases" && report "$rel:$line cites alias $id (react-js.md § 6.2)"
  done < <(grep -noE "$ID_RE" "$f")
done

while IFS= read -r id; do
  hits="$(grep -rnE "^(\| |#{2,4} )\`$id\`" "$DOCS" | cut -d: -f1,2)"
  count="$(printf '%s\n' "$hits" | grep -c .)"
  [ "$count" -gt 1 ] && report "$id declared $count times: $(printf '%s' "$hits" | tr '\n' ' ')"
done < <(grep -rhoE '^\| `REACT-FRM-[0-9]+`' "$DOCS" | grep -oE 'REACT-FRM-[0-9]+' | sort -u)

[ "$fail" -eq 0 ] && echo "ok: ${#FILES[@]} files checked, $(grep -c . <<<"$declared") IDs declared, no undeclared citation, no alias, no duplicate REACT-FRM-*"
exit "$fail"
