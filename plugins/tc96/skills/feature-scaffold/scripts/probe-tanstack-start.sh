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

  probe S2 "a feature with functions/ (or the older server/ beside api/)"
  found="$(find "$SRC/features" -mindepth 3 -maxdepth 3 -path '*/functions/*.functions.ts' 2>/dev/null | head -1)"
  if [ -z "$found" ]; then
    for d in $(find "$SRC/features" -mindepth 2 -maxdepth 2 -type d -name server 2>/dev/null); do
      [ -d "$(dirname "$d")/api" ] && { found="$(dirname "$d")"; break; }
    done
  fi
  if [ -n "$found" ]; then echo "   ok ($found)"; else echo "no features/<c>/functions/*.functions.ts nor server/ beside api/ under $SRC/features" | show; fi

  probe S3 "the vocabulary"
  if [ -f "$SRC/config/vocabulary.ts" ]; then echo "   ok"; else echo "missing $SRC/config/vocabulary.ts" | show; fi

  probe S4 "the test-case tree"
  if [ -d test-cases ]; then echo "   ok"; else echo "missing test-cases/ at the root" | show; fi

HITS="$(hits)"
  if [ "$HITS" -eq 0 ]; then printf '\nstructure: adopted\n'; exit 0; fi
  printf '\nstructure: %s marker(s) missing — decide the structure before scaffolding\n' "$HITS"; exit 1
fi

C="$TARGET"
F="$SRC/features/$C"
[ -d "$F" ] || { echo "no such feature: $F"; exit 2; }
# The route folder sits under whatever parent the repository's private layout uses (`_authed/`, a workspace segment).
R="$(find "$SRC/routes" -type d -name "$C" 2>/dev/null | head -1)"

probe F1 "createServerFn outside functions/*.functions.ts"
for f in $(code "$F"); do
  case "$f" in "$F"/functions/*.functions.ts) continue ;; esac
  grep -Hn 'createServerFn' "$f"
done | show

probe F2 "the functions/ pair: a .functions.ts with no server function, or with no .server.ts of the same name; an api call outside .server.ts"
{
  for f in $(find "$F/functions" -type f -name '*.functions.ts' 2>/dev/null); do
    grep -q 'createServerFn' "$f" || echo "$f: defines no server function"
    [ -f "${f%.functions.ts}.server.ts" ] || echo "$f: no ${f%.functions.ts}.server.ts beside it"
  done
  for f in $(code "$F"); do
    case "$f" in *.server.ts) continue ;; esac
    grep -Hn 'createApiClient()' "$f"
  done
  [ -d "$F/server" ] && echo "$F/server/: the server functions live in functions/$C.functions.ts"
  [ -d "$F/api" ] && echo "$F/api/: the api calls live in functions/$C.server.ts"
} | show

# The build refuses these too (import protection); the probe names them before a build is run.
probe F3 "a .server.ts or a .client.ts imported where it must not be: a .server.ts outside functions/*.functions.ts and other .server.ts; a .client.ts outside a createClientOnlyFn file; either one in the barrel"
{
  for f in $(code "$F"); do
    case "$f" in *.server.ts|*.functions.ts) continue ;; esac
    grep -Hn -E "^import [^t].* from '[^']+\.server'" "$f"
  done
  for f in $(code "$F"); do
    case "$f" in *.client.ts) continue ;; esac
    grep -q -E "from '[^']+\.client'" "$f" && ! grep -q 'createClientOnlyFn' "$f" && echo "$f: imports a .client.ts without createClientOnlyFn"
  done
  [ -f "$F/index.ts" ] && grep -Hn -E "\.(server|client)'" "$F/index.ts"
} | show

probe F4 "the barrel: anything but export * from './…' (comments allowed)"
if [ -f "$F/index.ts" ]; then
  grep -Hnv -E "^export \* from '\./[^']+'$|^[[:space:]]*$|^[[:space:]]*(//|/\*|\*)" "$F/index.ts" | show
else
  echo "missing $F/index.ts" | show
fi

probe F5 "a route outside the folder form (dotted name, flat layout, no route folder; a guard feature mounts route/*-guard.ts instead; with src/routes.ts the files are declared there, dotted names included)"
{
  guards="$(find "$F/route" -name '*-guard.ts' 2>/dev/null)"
  if [ -f "$SRC/routes.ts" ]; then
    # Virtual file routes: src/routes.ts maps each URL to a file, so a dotted file name is the repository's choice.
    if [ -n "$guards" ]; then
      grep -rlE "beforeLoad: *[A-Za-z]+Guard" "$SRC/routes" >/dev/null 2>&1 || echo "$C has a guard that no route mounts as its beforeLoad"
    else
      grep -q -E "[/\`'\"]$C([./]|\.tsx)" "$SRC/routes.ts" || echo "no file of $C declared in $SRC/routes.ts"
    fi
  else
    find "$SRC/routes" -type f \( -name "$C.tsx" -o -name "$C.*.tsx" \) 2>/dev/null
    # A guard feature has no route folder of its own: a route file mounts its guard (route/*-guard.ts) instead.
    if [ -z "$R" ] && [ -n "$guards" ]; then
      grep -rlE "beforeLoad: *[A-Za-z]+Guard" "$SRC/routes" >/dev/null 2>&1 || echo "$C has a guard that no route mounts as its beforeLoad"
    elif [ -z "$R" ]; then
      echo "no route folder named $C under $SRC/routes"
    fi
    [ -n "$R" ] && find "$R" -type f -name '*.tsx' 2>/dev/null | while read -r f; do
      base="$(basename "$f" .tsx)"
      case "$base" in *.*) echo "$f" ;; esac
    done
  fi
} | show

probe F6 "a route with a loader and no errorComponent"
for f in $(code "$R"); do
  grep -q 'loader:' "$f" && ! grep -q 'errorComponent:' "$f" && echo "$f"
done | show

probe F7 "a route file that holds state or defines a server function"
for f in $(code "$R"); do grep -Hn -E 'useState|useEffect|useMutation|createServerFn' "$f"; done | show

probe F8 "the capability's words in its own vocabulary.ts, internal, not in the app's"
V="$(printf '%s' "$C" | sed -E 's/-([a-z])/\U\1/g')Vocabulary"
# A repository that keeps the feature's words in config/vocabulary.ts (its README says so) is read there.
VF="$F/vocabulary.ts"; [ ! -f "$VF" ] && [ -f "$F/config/vocabulary.ts" ] && VF="$F/config/vocabulary.ts"
{
  if [ ! -f "$VF" ]; then echo "missing $F/vocabulary.ts"
  elif ! grep -q -E "^export const $V = " "$VF"; then echo "$VF does not export $V"; fi
  [ -f "$F/index.ts" ] && grep -Hn -E "from '\./(config/)?vocabulary'" "$F/index.ts" | sed 's/$/  (the vocabulary is internal: keep it out of the barrel)/'
  grep -Hn -E "^  $C: \{" "$SRC/config/vocabulary.ts" 2>/dev/null | sed 's/$/  (the capability'"'"'s words belong in its feature)/'
  for f in $(code "$F"); do grep -Hn -E "\bvocabulary\.$C\b" "$f"; done
} | show

probe F9 "text written in a component or page instead of the vocabulary (heuristic)"
for d in components pages route; do
  for f in $(find "$F/$d" -type f -name '*.tsx' 2>/dev/null); do
    # text between tags on one line, or alone on its own line between them (two words or more); `=> T<` is a type, not a tag
    grep -Hn -E '(^|[^=])>[[:space:]]*[[:alpha:]][^<>{}=]{2,}<|^[[:space:]]+[[:alpha:]]+[[:space:]]+[[:alpha:][:space:].!?]+$' "$f" |
      grep -v -E '^[^:]+:[0-9]+:[[:space:]]*(//|\*|(return|throw|await|yield|case|typeof|new|export|import)[[:space:]])'
  done
done | show

probe F11 "an export of a .server.ts that no test of the app names"
for f in $(find "$F/functions" -type f -name '*.server.ts' 2>/dev/null); do
  for name in $(grep -o -E 'export (async )?(function|const|class) [A-Za-z_][A-Za-z0-9_]*' "$f" | awk '{print $NF}'); do
    grep -r -q -w "$name" "$APP/test" 2>/dev/null || echo "$f: $name"
  done
done | show

probe F12 "the test-case file"
found="$(find test-cases -mindepth 2 -maxdepth 2 -type f -name "$C.md" 2>/dev/null | head -1)"
[ -z "$found" ] && [ -n "$(find "test-cases/$C" -type f -name '*.md' 2>/dev/null | head -1)" ] && found="test-cases/$C/"
if [ -n "$found" ]; then echo "   ok ($found)"; else echo "no test-cases/<area>/$C.md nor test-cases/$C/ (cases kept under other names are fine: name them in the report)" | show; fi

probe F13 "the e2e folder"
if [ -d "apps/playwright/src/$C" ] || [ -d "apps/playwright/src/e2e/$C" ]; then echo "   ok"; else echo "no apps/playwright/src/$C/ (nor the older src/e2e/$C/)" | show; fi

probe F14 "a page of a state outside pages/ (route/ holds only the route pages), or a folder the structure does not have"
{
  for d in views screens; do [ -d "$F/$d" ] && echo "$F/$d/"; done
  find "$F/route" -type f -name '*-page.tsx' ! -name '*-route-page.tsx' 2>/dev/null | sed 's|$|: a page of a state lives in pages/|'
} | show

probe F15 "a file outside the feature that imports a path inside it (only route/$C-route may be reached past the barrel, and functions/$C.server only from another .server.ts)"
grep -rn -E "from '[^']*(features/|\.\./)$C/[^']+'" "$SRC" --include='*.ts' --include='*.tsx' 2>/dev/null |
  grep -v -E "^$F/" | grep -v -E "from '[^']*$C/route/$C-route'" |
  grep -v -E "^[^:]+\.server\.ts:[0-9]+:.*from '[^']*$C/functions/$C\.server'" | show

probe F16 "the shared core: the api client behind features/core/index.ts, imported through it"
{
  if [ ! -f "$SRC/features/core/index.ts" ]; then echo "missing $SRC/features/core/index.ts"
  else
    grep -r -q -E "export (async )?(function|const) createApiClient\b" "$SRC/features/core" 2>/dev/null || echo "features/core does not define createApiClient"
  fi
  for f in $(code "$F"); do
    grep -Hn -E "import .*\bcreateApiClient\b.* from '" "$f" | grep -v -E "from '(\.\./)+core'"
  done
} | show

probe F17 "the query client: one per router, created in getRouter, with a freshness window"
{
  grep -q 'setupRouterSsrQueryIntegration' "$SRC/router.tsx" 2>/dev/null || echo "$SRC/router.tsx: no setupRouterSsrQueryIntegration"
  grep -q 'staleTime' "$SRC/router.tsx" 2>/dev/null || echo "$SRC/router.tsx: no staleTime (a server-rendered query is read again at hydration)"
} | show

probe F18 "a route loader that does not fill the query cache (it should await context.queryClient.query)"
for f in $(code "$R"); do
  grep -q 'loader:' "$f" && ! grep -q 'queryClient' "$f" && echo "$f"
done | show

probe F19 "a page of a state that reads the router or the cache (only the route page does)"
for f in $(find "$F/pages" -type f -name '*-page.tsx' 2>/dev/null); do
  grep -Hn -E 'useSuspenseQuery|useQuery\(|getRouteApi|useLoaderData|useSearch\(|useParams\(' "$f"
done | show

probe F20 "a write that reloads the route instead of invalidating the queries, or a hook that only wraps one query"
{
  for d in components hooks forms; do
    for f in $(code "$F/$d"); do grep -Hn 'router\.invalidate' "$f"; done
  done
  for f in $(code "$F/hooks"); do
    grep -q -E 'useSuspenseQuery|useQuery\(' "$f" && ! grep -q -E 'useState|useMutation|useEffect|useReducer' "$f" && echo "$f: wraps a query (read it with useSuspenseQuery in the route page)"
  done
} | show

probe F21 "a query key or a mutationFn written outside lib/ (they live in lib/$C-queries.ts and lib/$C-mutations.ts)"
for d in components hooks forms route; do
  for f in $(code "$F/$d"); do grep -Hn -E 'queryKey: *\[|mutationFn:|queryFn:' "$f"; done
done | show

  probe F22 "the platform feature of errors: settle, unwrap, the guard and the router's pages behind features/error/index.ts, imported through it, registered on the router"
{
  if [ ! -f "$SRC/features/error/index.ts" ]; then echo "missing $SRC/features/error/index.ts (see references/tanstack-start/errors.md)"
  else
    for name in settle unwrap throwAppError requirePermission AppErrorPage AppNotFoundPage FramelessShell; do
      grep -r -q -E "export (async )?(function|const) $name\b" "$SRC/features/error" 2>/dev/null || echo "features/error does not define $name"
    done
    grep -rn -E "from '\.\./\.\./[a-z-]+'" "$SRC/features/error" 2>/dev/null | grep -v -E "from '\.\./\.\./(core|auth)'" | sed 's|$|: features/error imports only the platform features (core, auth)|'
  fi
  grep -q 'defaultErrorComponent\|errorRouterOptions' "$SRC/router.tsx" 2>/dev/null || echo "$SRC/router.tsx: the router does not register the error pages of features/error"
  for f in $(code "$F"); do
    grep -Hn -E "import .*\b(settle|failureOf|succeeded|mapOutcome|unwrap|throwAppError|requirePermission|NoPermission)\b.* from '" "$f" | grep -v -E "from '(\.\./)+error'"
  done
} | show

probe F23 "the older 403 shape: forbiddenFrom, isForbidden or a null 404 in the feature (move it to an Outcome, references/errors.md)"
for f in $(code "$F"); do
  grep -Hn -E "\b(forbiddenFrom|isForbidden|Forbidden)\b|error\?\.status === (403|404)" "$f" | grep -v -E "^[^:]+:[0-9]+: *Forbidden:"
done | show

probe F24 "an error page of its own: a pages/*error* file in the feature, or an errorComponent / notFoundComponent in its routes"
{
  find "$F/pages" "$F/route" -type f -name '*error*' 2>/dev/null
  for f in $(code "$R"); do grep -Hn -E 'errorComponent:|notFoundComponent:' "$f"; done
} | show

HITS="$(hits)"
if [ "$HITS" -eq 0 ]; then printf '\n%s: clean\n' "$C"; exit 0; fi
printf '\n%s: %s probe(s) with hits\n' "$C" "$HITS"; exit 1
