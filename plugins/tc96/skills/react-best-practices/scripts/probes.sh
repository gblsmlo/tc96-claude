#!/usr/bin/env bash
# react-best-practices probes. Usage: bash probes.sh [target]  (default: src, or . without src)
# Each hit prints file:line and the ID to cite. A probe points; it is not a finding.
# The Effect probe prints REACT-PAT-01: that rule has its canonical home outside REACT-BP-*.
set -uo pipefail

TARGET="${1:-}"
if [ -z "$TARGET" ]; then [ -d src ] && TARGET=src || TARGET=.; fi
GLOBS=(-g '*.{ts,tsx,js,jsx}' -g '!node_modules' -g '!dist')
hits=0
SEEN="$(mktemp)"
trap 'rm -f "$SEEN"' EXIT

emit() {
  local l key
  while IFS= read -r l; do
    key="$(cut -d: -f1,2 <<<"$l")  $1"
    grep -qxF -- "$key" "$SEEN" && continue
    echo "$key" >> "$SEEN"
    printf '%s  %s\n' "$key" "$2"
    hits=$((hits + 1))
  done
}

if command -v rg >/dev/null 2>&1; then
  search() { rg -n --no-heading "${GLOBS[@]}" "$@" "$TARGET" 2>/dev/null; }
  search_multi() { rg -n --no-heading -U "${GLOBS[@]}" "$@" "$TARGET" 2>/dev/null; }
else
  search() { grep -rnE --include='*.ts' --include='*.tsx' --include='*.js' --include='*.jsx' --exclude-dir=node_modules --exclude-dir=dist "$@" "$TARGET" 2>/dev/null; }
  search_multi() { search "$@" | head -0; }
fi

emit REACT-BP-22 "numeric value before && in JSX renders 0; use > 0 ? <X /> : null" < <(
  search -e '\b(length|count|total|size|qty|quantity|num[A-Z]\w*)\s*&&\s*<')

nested_components() {
  local l f n indent
  search -e '^\s+(const|function)\s+[A-Z]\w*\s*(=\s*(\([^)]*\)|\w+)\s*=>|\()' | while IFS= read -r l; do
    f="${l%%:*}"; n="${l#*:}"; echo "$f:${n%%:*}"
  done
}
emit REACT-BP-19 "component declared inside another scope" < <(nested_components)

emit REACT-BP-03 "non-primitive default in parameters; hoist a module constant" < <(
  search -e '(function\s+\w+|=>)\s*\(?\s*\{[^)]*=\s*(\[\]|\{\})'
  search -e '\(\{[^)]*\b\w+\s*=\s*(\[\]|\{\})\s*[,}]')

emit REACT-PAT-01 "useEffect only calls setState from props/state; derive in render" < <(
  search_multi -e 'useEffect\(\(\)\s*=>\s*\{\s*set[A-Z]\w*\([^;]*\);?\s*\},\s*\[[^\]]+\]\)' | head -n 1000 | grep -E '^[^:]+:[0-9]+:.*useEffect')

emit REACT-BP-07 "consecutive awaits; check whether the second depends on the first" < <(
  search_multi -e '(const|let)\s+\w+\s*=\s*await\s[^\n]*\n\s*(const|let)\s+\w+\s*=\s*await\s' | grep -E '^[^:]+:[0-9]+:' | head -n 1000 | awk -F: '!s[$1]++ || 1' | awk 'NR % 2 == 1')

emit REACT-BP-16 "scroll/touch listener without { passive: true }" < <(
  search -e "addEventListener\(\s*['\"](scroll|touchstart|touchmove|wheel)['\"]" | grep -v 'passive')

if [ "$hits" -eq 0 ]; then echo "no hits in $TARGET"; else echo "$hits candidate(s); read each before reporting"; fi
exit 0
