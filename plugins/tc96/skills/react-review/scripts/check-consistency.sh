#!/usr/bin/env bash
# Fails when this skill cites an ID that no note declares, cites an alias of react-js.md § 6.2,
# or declares a rule itself (a heading or table row that starts with an ID, outside the generated id-map.md).
set -uo pipefail

SKILL="$(cd "$(dirname "$0")/.." && pwd)"
CLAUDE="$(cd "$SKILL/../.." && pwd)"
DOCS="$CLAUDE/docs"
fail=0

ID_RE='(REACT|RHF|TSQ|TSR)-[A-Z0-9]+-[0-9]+'
DECL_RE="^(#{2,4} |\\| )\`$ID_RE\`"

declared="$(grep -rhE "$DECL_RE" "$DOCS" | grep -oE "$ID_RE" | sort -u)"
# RHF rules now live in the react-hook-form skill, one per file, declared by its `id:` front matter; folded old IDs are its `aliases:`.
declared="$(printf '%s\n%s\n' "$declared" "$(sed -n -e 's/^id: \(RHF-[A-Z0-9]*-[0-9]*\)$/\1/p' -e '/^aliases:/{s/[][,]/ /g;s/^aliases://;s/ \+/\n/g;p}' "$(dirname "$0")/../../react-hook-form/references/rules/"*.md)" | grep . | sort -u)"
aliases="$(awk '/^### 6\.2/,/^### (Fam|Full families)/' "$DOCS/react/react-js.md" \
  | grep -E '^\|' | awk -F'|' 'NR > 2 { print $4 }' | grep -oE "$ID_RE" | sort -u)"

mapfile -t CHECKED < <(find "$SKILL" -type f \( -name '*.md' -o -name '*.sh' \) | sort)

for f in "${CHECKED[@]}"; do
  rel="${f#"$CLAUDE"/}"
  while IFS=: read -r line id; do
    if grep -qx "$id" <<<"$aliases"; then
      echo "FAIL $rel:$line cites alias $id (cite the canonical ID, react-js.md § 6.2)"; fail=1
    elif ! grep -qx "$id" <<<"$declared"; then
      echo "FAIL $rel:$line cites undeclared $id"; fail=1
    fi
  done < <(grep -noE "$ID_RE" "$f")
  case "$f" in */references/id-map.md) continue ;; esac
  case "$f" in *.md)
    while IFS=: read -r line _; do
      echo "FAIL $rel:$line declares a rule inside this skill (rules live in the notes)"; fail=1
    done < <(grep -nE "$DECL_RE" "$f")
    while IFS=: read -r line _; do
      echo "FAIL $rel:$line has a \"Fix:\" line (the review never fixes)"; fail=1
    done < <(grep -nE '^[[:space:]]*Fix:' "$f" | grep -v 'no "Fix:"')
  ;; esac
done

if [ "$fail" -eq 0 ]; then
  n="$(grep -ohE "$ID_RE" "${CHECKED[@]}" | sort -u | wc -l)"
  echo "OK: $n distinct IDs cited, all declared, no alias, no rule declared in this skill, no Fix: line"
fi
exit "$fail"
