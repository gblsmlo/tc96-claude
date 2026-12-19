#!/usr/bin/env bash
# Regenerates references/id-map.md for the Bun runtime and package skills, from
# docs/bun/bun.md § 28. Covers BUN-CORE-*, BUN-RT-*, BUN-PKG-* and BUN-SYS-*. The
# BUN-TEST-* family has a generator of its own, in bun-test-review/scripts/.
# The map is a router: ID -> doc -> section. It never copies the rule's text.
#
# Source: the table rows `| `BUN-XX-NN` | rule | § N |` of § 28.1-28.5. The section is the
# H2 heading of the first § in the row's Topic column.
set -euo pipefail

BASE="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/docs/bun}"
FAMILY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DOC="$BASE/bun.md"

scan() {
  awk '
    /^## [0-9]+\. / { n = $2; sub(/\.$/, "", n); h = $0; sub(/^## /, "", h); title[n] = h }
    /^## 28\. /     { in28 = 1; next }
    /^### 28\.6 /   { in28 = 0 }
    in28 && /^\| `BUN-(CORE|RT|PKG|SYS)-[0-9]+` \|/ {
      id = $2; gsub(/`/, "", id)
      cols = split($0, a, "|")
      if (match(a[cols - 1], /[0-9]+/) == 0) next
      topic = substr(a[cols - 1], RSTART, RLENGTH)
      printf "%s\t%s\n", id, topic
    }
  ' "$DOC"
}

headings() {
  awk '/^## [0-9]+\. / { n = $2; sub(/\.$/, "", n); h = $0; sub(/^## /, "", h); print n "\t" h }' "$DOC"
}

TMP="$(mktemp)"
{
  echo "---"
  echo "generated-by: skills/bun/bun-runtime/scripts/generate-id-map.sh"
  echo "description: Index of the BUN-CORE, BUN-RT, BUN-PKG and BUN-SYS rules by doc and section."
  echo "generated-at: $(date +%F)"
  echo "---"
  echo
  echo "# ID map \`BUN-CORE/RT/PKG/SYS-*\`"
  echo
  echo "An index, not a copy. The \`BUN-TEST-*\` family is **not** here: it has a generator"
  echo "of its own, in \`bun-test-review/scripts/generate-id-map.sh\`."
  echo "Regenerate with \`bash skills/bun/bun-runtime/scripts/generate-id-map.sh\`."
  echo
  echo "| ID | Doc | Section |"
  echo "| --- | --- | --- |"
  scan | awk -F'\t' 'NR == FNR { title[$1] = $2; next }
                     !seen[$1]++ { printf "| `%s` | [Bun](../../../docs/bun/bun.md) | %s |\n", $1, (($2) in title ? title[$2] : "—") }' <(headings) -
} > "$TMP"

count=0
for s in runtime workspace; do
  [ -d "$FAMILY/bun-$s/references" ] || continue
  cp "$TMP" "$FAMILY/bun-$s/references/id-map.md"
  count=$((count + 1))
done
echo "written into $count skills ($(grep -c '^| `BUN' "$TMP") IDs)"
rm -f "$TMP"
