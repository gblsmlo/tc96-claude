#!/usr/bin/env bash
# collection-loading probe.
#   probe.sh <repo>            the route loaders that still await their reads, and whether the shared helpers exist
#   probe.sh <repo> <feature>  one feature against the pattern (references/pattern.md); exit 1 when a piece is missing
set -uo pipefail

repo="${1:?usage: probe.sh <repo> [feature]}"
feature="${2:-}"
admin="$repo/apps/admin/src"
routes="$admin/routes"
helpers="$admin/features/core/query/use-collection-query.ts"

[ -d "$routes" ] || { echo "no $routes: not a tc96-mono admin" >&2; exit 2; }

blocking_loader() {
  grep -qE 'loader: *async|await +(Promise\.all|queryClient\.(query|ensureQueryData|fetchQuery))' "$1"
}

if [ -z "$feature" ]; then
  echo "== loaders that await their reads"
  found=0
  while IFS= read -r file; do
    grep -q 'loader' "$file" || continue
    blocking_loader "$file" || continue
    found=1
    case "$file" in
      *'$id'*|*'$'*'Id'*) echo "detail     ${file#"$repo"/}  (a single item: out of scope)" ;;
      *) echo "collection ${file#"$repo"/}" ;;
    esac
  done < <(find "$routes" -type f \( -name '*.tsx' -o -name '*.ts' \) | sort)
  [ "$found" = 1 ] || echo "none"
  echo
  echo "== shared helpers ($helpers)"
  if [ -f "$helpers" ]; then
    for name in awaitOnServer prefetchQuery useCollectionQuery useCatalogQuery EMPTY_PAGE NO_ITEMS; do
      grep -q "export.*\b$name\b" "$helpers" && echo "ok      $name" || echo "MISSING $name"
    done
  else
    echo "MISSING the file: create it from references/pattern.md § The shared helpers"
  fi
  exit 0
fi

dir="$admin/features/$feature"
[ -d "$dir" ] || { echo "no feature folder $dir" >&2; exit 2; }

hits=0
check() { # check <id> <ok?> <message>
  if [ "$2" = 1 ]; then echo "ok   $1 $3"; else echo "HIT  $1 $3"; hits=$((hits + 1)); fi
}
has() { grep -qE "$1" "$2" 2>/dev/null && echo 1 || echo 0; }
lacks() { grep -qE "$1" "$2" 2>/dev/null && echo 0 || echo 1; }

route_file=""
while IFS= read -r f; do
  [[ "$f" == *'$id'* ]] && continue
  grep -qE 'validateSearch|loaderDeps' "$f" && { route_file="$f"; break; }
done < <(grep -rlE "features/$feature/route/" "$routes" 2>/dev/null | sort)
prefetch=$(find "$dir/lib" -name 'prefetch-*-page.ts' 2>/dev/null | head -1)
route_page=$(grep -lE 'useLoaderDeps' "$dir"/route/*-route-page.tsx 2>/dev/null | head -1)
page=$(find "$dir/pages" -name "*-page.tsx" ! -name '*-empty-page.tsx' ! -name '*-single-page.tsx' 2>/dev/null | head -1)

echo "== $feature"
echo "route file: ${route_file:-none}"
echo "route page: ${route_page:-none}"
echo "page:       ${page:-none}"
echo

check CL1 "$([ -n "$prefetch" ] && has 'awaitOnServer' "$prefetch" || echo 0)" "lib/prefetch-<c>-page.ts waits with awaitOnServer"
if [ -n "$route_file" ]; then
  check CL2 "$(blocking_loader "$route_file" && echo 0 || echo 1)" "the loader awaits nothing in the browser"
  check CL3 "$(has 'prefetch[A-Z][A-Za-z]*Page' "$route_file")" "the loader calls prefetch<C>Page"
  check CL4 "$(lacks 'errorComponent|pendingComponent' "$route_file")" "no errorComponent or pendingComponent on the route"
  check CL5 "$(has 'rejectForbidden' "$route_file")" "the loader rejects a cached refusal (error standard)"
else
  check CL2 0 "a collection route file mounts route/<c>-route-page"
fi
if [ -n "$route_page" ]; then
  check CL6 "$(has 'useCollectionQuery' "$route_page")" "the list is read with useCollectionQuery"
  check CL7 "$(lacks 'useSuspenseQuery' "$route_page")" "no useSuspenseQuery left in the route page"
  check CL8 "$(has 'rejectForbidden\(' "$route_page")" "a refused list is thrown during render"
  check CL9 "$(lacks 'select: *rejectForbidden' "$route_page")" "no select: rejectForbidden (useCollectionQuery would swallow it)"
  check CL10 "$(has 'loading=' "$route_page")" "the route page passes loading down"
fi
if [ -n "$page" ]; then
  check CL11 "$(has 'loading' "$page")" "the empty page waits for the list (no flash while loading)"
fi
check CL12 "$(grep -rqE 'pending=\{' "$dir/components" 2>/dev/null && echo 1 || echo 0)" "a component passes pending to the tc96 block"

echo
echo "$hits hit(s)"
[ "$hits" = 0 ]
