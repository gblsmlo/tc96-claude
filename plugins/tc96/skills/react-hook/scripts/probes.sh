#!/usr/bin/env bash
# react-hook probes. Usage: bash probes.sh [target]  (default: src, or . without src)
# Each hit prints file:line and the ID to cite. A probe points; it is not a finding.
# Probes print the canonical ID: REACT-HOOK-04/06, REACT-HK-02/03, REACT-EFFECT-08, REACT-REF-01.
set -uo pipefail

TARGET="${1:-}"
if [ -z "$TARGET" ]; then [ -d src ] && TARGET=src || TARGET=.; fi
GLOBS=(-g '*.{ts,tsx,js,jsx}' -g '!node_modules' -g '!dist' -g '!*.test.*' -g '!*.stories.*')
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
  list_files() { rg -l "${GLOBS[@]}" "$@" "$TARGET" 2>/dev/null; }
else
  search() { grep -rnE --include='*.ts' --include='*.tsx' --include='*.js' --include='*.jsx' --exclude='*.test.*' --exclude='*.stories.*' --exclude-dir=node_modules --exclude-dir=dist "$@" "$TARGET" 2>/dev/null; }
  search_multi() { search "$@" | head -0; }
  list_files() { grep -rlE --include='*.ts' --include='*.tsx' --exclude='*.test.*' --exclude='*.stories.*' --exclude-dir=node_modules --exclude-dir=dist "$@" "$TARGET" 2>/dev/null; }
fi

emit REACT-HOOK-04 "export from a hooks/ folder without the use prefix; a Hook starts with use, a plain function is not a Hook (REACT-HOOK-05)" < <(
  search -e 'export\s+(async\s+)?(function|const)\s+[a-z]\w*' \
    | grep -E '^[^:]*/hooks/' \
    | grep -vE 'export\s+(async\s+)?(function|const)\s+use[A-Z]')

emit REACT-HK-03 "useEffect whose body only calls a setter on a dependency; reset through key or derive in render (REACT-PAT-01)" < <(
  search_multi -e 'useEffect\(\(\)\s*=>\s*\{\s*(if\s*\([^)]*\)\s*)?set[A-Z]\w*\([^;]*\);?\s*\},\s*\[[^\]]+\]\)' \
    | grep -E '^[^:]+:[0-9]+:.*useEffect')

effect_event_names() {
  search -o -e 'const\s+\w+\s*=\s*useEffectEvent' \
    | sed -E 's/^([^:]+):([0-9]+):const\s+(\w+).*/\1 \3/'
}

effect_event_misuse() {
  local f name
  while read -r f name; do
    [ -n "$f" ] || continue
    grep -nE "=\{\s*$name\s*\}" "$f" | sed "s|^|$f:|"
    grep -nE "\[[^]]*\b$name\b[^]]*\]" "$f" | grep -E ',\s*\[|^\S*\s*\}, \[' | sed "s|^|$f:|"
    grep -nE "useCallback\(.*\b$name\(" "$f" | sed "s|^|$f:|"
    awk -v n="$name" -v f="$f" '
      /useCallback\(/ { cb = NR }
      cb && NR - cb < 8 && $0 ~ ("[^.A-Za-z_]" n "\\(") && $0 !~ /useEffectEvent/ { print f ":" NR ":" $0 }
    ' "$f"
  done < <(effect_event_names)
}
emit REACT-HK-02 "useEffectEvent result passed as a prop, listed in deps or called from a callback; keep a ref written in an Effect (REACT-EFFECT-07, REACT-EFFECT-08)" < <(effect_event_misuse)

emit REACT-REF-01 ".current assigned at the top level of a function body, during render" < <(
  search -e '^  [A-Za-z_]\w*\.current\s*=[^=]' | grep -vE '^\S+:[0-9]+:\s*//')

wide_returns() {
  local f
  while IFS= read -r f; do
    awk -v f="$f" '
      /(function\s+use[A-Z]|const\s+use[A-Z]\w*\s*=)/ { inhook = 1 }
      inhook && /^\s*return \{[^}]*\}/ {
        line = $0; n = gsub(/,/, ",", line)
        if (n + 1 > 6) print f ":" NR ":" $0
        next
      }
      inhook && /^\s*return \{\s*$/ { start = NR; count = 0; open = 1; next }
      open && /^\s*\}\)?;?\s*$/ { if (count > 6) print f ":" start ":return { ... " count " fields }"; open = 0; next }
      open && /^\s*[A-Za-z_.]+[,:]|^\s*\.\.\./ { count++ }
    ' "$f"
  done < <(list_files -e '(function\s+use[A-Z]|const\s+use[A-Z]\w*\s*=)')
}
emit REACT-HOOK-06 "a use* function returns an object literal of more than six fields; a Hook that returns many things is hiding a component" < <(wide_returns)

if [ "$hits" -eq 0 ]; then echo "no hits in $TARGET"; else echo "$hits candidate(s); read each before reporting"; fi
exit 0
