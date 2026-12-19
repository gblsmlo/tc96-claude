#!/usr/bin/env bash
# Regenerates references/id-map.md for the two Bun test skills, from docs/bun/bun-test.md.
# An index, not a copy: ID -> doc -> section.
#
# Source: the rule table of § 13 (which IDs exist) and § 13.1 "Where each rule applies"
# (the section of each rule; the first topic that lists the rule wins).
set -euo pipefail

BASE="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/docs/bun}"
FAMILY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DOC="$BASE/bun-test.md"

rows() {
  awk '
    /^## [0-9]+\. / { n = $2; sub(/\.$/, "", n); h = $0; sub(/^## /, "", h); title[n] = h }
    /^## 13\. /     { in13 = 1; next }
    /^### 13\.2 /   { in13 = 0 }
    in13 && /^\| `BUN-TEST-[0-9]+` \|/ { id = $2; gsub(/`/, "", id); ids[++k] = id }
    in13 && /^\| § [0-9]+ / {
      n = $3
      line = $0; sub(/^\|[^|]*\|/, "", line)
      while (match(line, /`[0-9]+`/)) {
        r = substr(line, RSTART + 1, RLENGTH - 2); line = substr(line, RSTART + RLENGTH)
        if (!(r in sec)) sec[r] = n
      }
    }
    END {
      for (i = 1; i <= k; i++) {
        id = ids[i]; r = substr(id, 10)
        printf "%s\t%s\n", id, ((r in sec) ? title[sec[r]] : "—")
      }
    }
  ' "$DOC"
}

TMP="$(mktemp)"
{
  echo "---"
  echo "generated-by: skills/bun/bun-test-review/scripts/generate-id-map.sh"
  echo "description: Index of the BUN-TEST rules by doc and section."
  echo "generated-at: $(date +%F)"
  echo "---"
  echo
  echo "# ID map \`BUN-TEST-*\`"
  echo
  echo "An index, not a copy: it says **where** the rule applies, never what it says."
  echo "The whole family is declared in § 13 of [Bun Test](../../../docs/bun/bun-test.md); the section below is the topic where the rule applies."
  echo "It runs from \`BUN-TEST-01\` to \`BUN-TEST-33\`: **never invent an ID outside that range**."
  echo "Regenerate with \`bash skills/bun/bun-test-review/scripts/generate-id-map.sh\`."
  echo
  echo "| ID | Doc | Section |"
  echo "| --- | --- | --- |"
  rows | awk -F'\t' '{ printf "| `%s` | [Bun Test](../../../docs/bun/bun-test.md) | %s |\n", $1, $2 }'
} > "$TMP"

for s in build review; do
  cp "$TMP" "$FAMILY/bun-test-$s/references/id-map.md"
done
echo "written into 2 skills ($(grep -c '^| `BUN-TEST' "$TMP") IDs)"
rm -f "$TMP"
