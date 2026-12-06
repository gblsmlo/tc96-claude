#!/usr/bin/env bash
# The structure's known drifts for one capability of a client app born from tc96-mono.
#   bash probe.sh <repo-root> --structure [app]       does the repository use the structure at all?
#   bash probe.sh <repo-root> <capability> [app]      the drifts of features/<capability> and its routes
# app defaults to apps/admin. Read-only. Exit 0 clean, 1 with hits, 2 bad input.
# A hit is a candidate: confirm it in the code before fixing or reporting it.
set -uo pipefail
export LC_ALL=C.UTF-8

ROOT="${1:-}"; TARGET="${2:-}"; APP="${3:-apps/admin}"
[ -n "$ROOT" ] && [ -n "$TARGET" ] || { sed -n '2,6p' "$0"; exit 2; }
[ -d "$ROOT" ] || { echo "no such directory: $ROOT"; exit 2; }
cd "$ROOT" || exit 2
SRC="$APP/src"
# `show` runs at the end of a pipe, in a subshell: the count lives in a file, not a variable.
HITS_FILE="$(mktemp)"; trap 'rm -f "$HITS_FILE"' EXIT

probe() { printf '\n== %s %s\n' "$1" "$2"; }
show() {  # up to 10 lines of hits, or "ok"
  local out; out="$(cat)"
  if [ -n "$out" ]; then
    printf '%s\n' "$out" | head -10 | sed 's/^/   /'
    echo x >> "$HITS_FILE"
  else
    echo "   ok"
  fi
}
hits() { wc -l < "$HITS_FILE" | tr -d ' '; }
code() { find "$@" -type f \( -name '*.ts' -o -name '*.tsx' \) 2>/dev/null; }

if [ "$TARGET" = "--structure" ]; then
  probe S1 "the private layout in folder form"
  if [ -f "$SRC/routes/_authed/route.tsx" ]; then echo "   ok"; else echo "missing $SRC/routes/_authed/route.tsx" | show; fi

  probe S2 "a feature with server/ beside api/"
  found=""
  for d in $(find "$SRC/features" -mindepth 2 -maxdepth 2 -type d -name server 2>/dev/null); do
    [ -d "$(dirname "$d")/api" ] && { found="$(dirname "$d")"; break; }
  done
  if [ -n "$found" ]; then echo "   ok ($found)"; else echo "no features/<c>/server/ beside an api/ under $SRC/features" | show; fi

  probe S3 "the vocabulary"
  if [ -f "$SRC/config/vocabulary.ts" ]; then echo "   ok"; else echo "missing $SRC/config/vocabulary.ts" | show; fi

  probe S4 "the test-case tree"
  if [ -d test-cases ]; then echo "   ok"; else echo "missing test-cases/ at the root" | show; fi

  HITS="$(hits)"
  if [ "$HITS" -eq 0 ]; then printf '\nstructure: adopted\n'; exit 0; fi
  printf '\nstructure: %s marker(s) missing — route to arch-app before scaffolding\n' "$HITS"; exit 1
fi

C="$TARGET"
F="$SRC/features/$C"
[ -d "$F" ] || { echo "no such feature: $F"; exit 2; }
# The route folder sits under whatever parent the repository's private layout uses (`_authed/`, a workspace segment).
R="$(find "$SRC/routes" -type d -name "$C" 2>/dev/null | head -1)"

probe F1 "createServerFn outside server/"
for f in $(code "$F"); do
  case "$f" in "$F"/server/*) continue ;; esac
  grep -Hn 'createServerFn' "$f"
done | show

probe F2 "a file of server/ that defines no server function"
for f in $(code "$F/server"); do grep -q 'createServerFn' "$f" || echo "$f"; done | show

# A type import is erased from the bundle, and api/forbidden.ts is the pure reader of the api's 403 that pages share.
probe F3 "a component, hook, form or route page that imports a call of api/ (the browser reaches the server only through server/)"
for d in components hooks forms route; do
  for f in $(code "$F/$d"); do
    grep -Hn "from '\.\./api/" "$f" | grep -v -E ":import type |from '\.\./api/forbidden'"
  done
done | show

probe F4 "the barrel: anything but export * from './…' (comments allowed)"
if [ -f "$F/index.ts" ]; then
  grep -Hnv -E "^export \* from '\./[^']+'$|^[[:space:]]*$|^[[:space:]]*(//|/\*|\*)" "$F/index.ts" | show
else
  echo "missing $F/index.ts" | show
fi

probe F5 "a route outside the folder form (dotted name, flat layout, no route folder)"
{
  find "$SRC/routes" -type f \( -name "$C.tsx" -o -name "$C.*.tsx" \) 2>/dev/null
  [ -n "$R" ] || echo "no route folder named $C under $SRC/routes"
  [ -n "$R" ] && find "$R" -type f -name '*.tsx' 2>/dev/null | while read -r f; do
    base="$(basename "$f" .tsx)"
    case "$base" in *.*) echo "$f" ;; esac
  done
} | show

probe F6 "a route with a loader and no errorComponent"
for f in $(code "$R"); do
  grep -q 'loader:' "$f" && ! grep -q 'errorComponent:' "$f" && echo "$f"
done | show

probe F7 "a route file that holds state or defines a server function"
for f in $(code "$R"); do grep -Hn -E 'useState|useEffect|useMutation|createServerFn' "$f"; done | show

probe F8 "the capability's words in its own vocabulary.ts, internal, not in the app's"
V="$(printf '%s' "$C" | sed -E 's/-([a-z])/\U\1/g')Vocabulary"
{
  if [ ! -f "$F/vocabulary.ts" ]; then echo "missing $F/vocabulary.ts"
  elif ! grep -q -E "^export const $V = " "$F/vocabulary.ts"; then echo "$F/vocabulary.ts does not export $V"; fi
  [ -f "$F/index.ts" ] && grep -Hn -E "from '\./vocabulary'" "$F/index.ts" | sed 's/$/  (the vocabulary is internal: keep it out of the barrel)/'
  grep -Hn -E "^  $C: \{" "$SRC/config/vocabulary.ts" 2>/dev/null | sed 's/$/  (the capability'"'"'s words belong in its feature)/'
  for f in $(code "$F"); do grep -Hn -E "\bvocabulary\.$C\b" "$f"; done
} | show

probe F9 "text written in a component or page instead of the vocabulary (heuristic)"
for d in components route; do
  for f in $(find "$F/$d" -type f -name '*.tsx' 2>/dev/null); do
    # text between tags on one line, or alone on its own line between them (two words or more); `=> T<` is a type, not a tag
    grep -Hn -E '(^|[^=])>[[:space:]]*[[:alpha:]][^<>{}=]{2,}<|^[[:space:]]+[[:alpha:]]+[[:space:]]+[[:alpha:][:space:].!?]+$' "$f" |
      grep -v -E '^[^:]+:[0-9]+:[[:space:]]*(//|\*|(return|throw|await|yield|case|typeof|new|export|import)[[:space:]])'
  done
done | show

probe F11 "an export of api/ that no test of the app names"
for f in $(code "$F/api"); do
  for name in $(grep -o -E 'export (async )?(function|const|class) [A-Za-z_][A-Za-z0-9_]*' "$f" | awk '{print $NF}'); do
    grep -r -q -w "$name" "$APP/test" 2>/dev/null || echo "$f: $name"
  done
done | show

probe F12 "the test-case file"
found="$(find test-cases -mindepth 2 -maxdepth 2 -type f -name "$C.md" 2>/dev/null | head -1)"
[ -z "$found" ] && [ -n "$(find "test-cases/$C" -type f -name '*.md' 2>/dev/null | head -1)" ] && found="test-cases/$C/"
if [ -n "$found" ]; then echo "   ok ($found)"; else echo "no test-cases/<area>/$C.md nor test-cases/$C/ (cases kept under other names are fine: name them in the report)" | show; fi

probe F13 "the e2e folder"
if [ -d "apps/playwright/src/e2e/$C" ]; then echo "   ok"; else echo "no apps/playwright/src/e2e/$C/" | show; fi

probe F14 "a folder the structure does not have (the pages live in route/)"
for d in pages views screens; do [ -d "$F/$d" ] && echo "$F/$d/"; done | show

probe F15 "a file outside the feature that imports a path inside it (only route/$C-route may be reached past the barrel)"
grep -rn -E "from '[^']*(features/|\.\./)$C/[^']+'" "$SRC" --include='*.ts' --include='*.tsx' 2>/dev/null |
  grep -v -E "^$F/" | grep -v -E "from '[^']*$C/route/$C-route'" | show

HITS="$(hits)"
if [ "$HITS" -eq 0 ]; then printf '\n%s: clean\n' "$C"; exit 0; fi
printf '\n%s: %s probe(s) with hits\n' "$C" "$HITS"; exit 1
