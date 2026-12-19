#!/usr/bin/env bash
# Security probes of react-security. Read-only.
# Usage: bash probes.sh [--include-tests] [--root DIR] [paths...]
#   paths   default: src, or . when src does not exist. Run from the app root (where package.json is).
#   --root  where CI config is searched; default: the git top level.
#
# Every hit line is:  <TAG>  <ID>  <path>:<line>  <code>  [<why>]
#   LEAD      read it; it becomes a finding only after reading
#   DEFENDED  a defense was found next to it; confirm it holds, never report without reading
#   READ      the rule has no reliable probe; read what is listed
#   N/A       the rule does not apply to this project's profile
set -uo pipefail

INCLUDE_TESTS=0; ROOT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --include-tests) INCLUDE_TESTS=1; shift ;;
    --root) ROOT="$2"; shift 2 ;;
    *) break ;;
  esac
done
if [ $# -eq 0 ]; then [ -d src ] && set -- src || set -- .; fi
[ -n "$ROOT" ] || ROOT="$(git rev-parse --show-toplevel 2>/dev/null </dev/null || pwd)"

EXCL=(-g '!node_modules' -g '!dist' -g '!build' -g '!.next' -g '!coverage' -g '!*.lock' -g '!*.lockb' -g '!package-lock.json' -g '!pnpm-lock.yaml')
if [ "$INCLUDE_TESTS" -eq 0 ]; then
  EXCL+=(-g '!*.test.*' -g '!*.spec.*' -g '!*.stories.*' -g '!**/stories/**' -g '!**/__tests__/**'
         -g '!**/__mocks__/**' -g '!**/mock/**' -g '!**/mocks/**' -g '!**/e2e/**' -g '!**/test/**' -g '!**/fixtures/**')
fi
CODE=(rg -n --no-messages "${EXCL[@]}" --type-add 'rx:*.{ts,tsx,js,jsx,mjs,cjs}' -trx)
JSX=(rg -n --no-messages "${EXCL[@]}" --type-add 'jx:*.{jsx,tsx}' -tjx)

heading() { printf '\n== %s  %s\n' "$1" "$2"; }
emit() {  # emit TAG ID "path:line:code" [why]
  local tag="$1" id="$2" hit="$3" why="${4:-}"
  local loc="${hit%%:*}"; local rest="${hit#*:}"; local ln="${rest%%:*}"; local code="${rest#*:}"
  code="$(printf '%s' "$code" | sed 's/^[[:space:]]*//' | cut -c1-140)"
  printf '%-9s %s  %s:%s  %s' "$tag" "$id" "$loc" "$ln" "$code"
  [ -n "$why" ] && printf '  [%s]' "$why"
  printf '\n'
}
na() { printf '%-9s %s  %s\n' "N/A" "$1" "$2"; }
# A here-string, not a pipe: under pipefail, `printf | rg -q` fails when rg exits before printf finishes.
has() { rg -q --no-messages -e "$2" <<<"$1"; }

# The file itself plus the local modules it imports (one level): a defense often lives in a helper.
related_files() {
  local f="$1" dir spec base cand ext
  echo "$f"
  dir="$(dirname "$f")"
  rg -o --no-messages "from ['\"]([^'\"]+)['\"]" -r '$1' "$f" </dev/null | while IFS= read -r spec; do
    case "$spec" in
      @/*) base="src/${spec#@/}" ;;
      ./*|../*) base="$dir/$spec" ;;
      *) continue ;;
    esac
    for ext in "" .ts .tsx .js .jsx /index.ts /index.tsx /index.js; do
      cand="$base$ext"
      [ -f "$cand" ] && { echo "$cand"; break; }
    done
  done
}
defended_by() {  # defended_by <file> <regex> → prints the file that holds the defense
  local f="$1" re="$2" r
  while IFS= read -r r; do
    rg -q --no-messages -e "$re" "$r" </dev/null && { echo "$r"; return 0; }
  done < <(related_files "$f")
  return 1
}

# ---------------------------------------------------------------- profile
PKGS="$(rg --files --no-messages -g 'package.json' -g '!node_modules' --max-depth 3 . </dev/null)"
dep() { [ -n "$PKGS" ] && rg -q --no-messages "\"$1\"\\s*:" $PKGS </dev/null; }
RSC=0; NEXT=0; RR_FW=0; VITE=0; PM=npm
dep next && NEXT=1
{ [ "$NEXT" -eq 1 ] || dep 'react-server-dom-[a-z]+' || dep '@vitejs/plugin-rsc' || dep waku; } && RSC=1
{ dep '@react-router/dev' || dep '@remix-run/dev'; } && RR_FW=1
dep vite && VITE=1
[ -f bun.lock ] || [ -f bun.lockb ] && PM=bun
[ -f pnpm-lock.yaml ] && PM=pnpm
[ -f yarn.lock ] && PM=yarn
REACT_V="$(rg -o --no-messages '"react"\s*:\s*"[^0-9]*([0-9]+)' -r '$1' $PKGS </dev/null | head -n1 | sed 's/.*://')"

heading "PROFILE" "decides which rules apply"
printf '   react=%s  rsc=%s  next=%s  react-router-framework=%s  vite=%s  package-manager=%s  ci-root=%s  tests=%s\n' \
  "${REACT_V:-?}" "$RSC" "$NEXT" "$RR_FW" "$VITE" "$PM" "$ROOT" "$([ $INCLUDE_TESTS -eq 1 ] && echo included || echo excluded)"
echo "   -- versions to check against each rule's advisory:"
[ -n "$PKGS" ] && rg -n --no-messages \
  '"(react|react-dom|next|react-router|@react-router/[a-z-]+|@remix-run/[a-z-]+|react-server-dom-[a-z]+|dompurify|isomorphic-dompurify|react-markdown|rehype-raw|vite)"\s*:' \
  $PKGS </dev/null | sed 's/^/   /'

# ---------------------------------------------------------------- RSC family
heading "REACT-SEC-01/02" "RSC packages"
if [ "$RSC" -eq 0 ]; then na REACT-SEC-01 "no RSC framework or react-server-dom-* dependency"; na REACT-SEC-02 "same"
else
  for p in $PKGS; do
    rg -n --no-messages '"(next|react-server-dom-[a-z]+)"\s*:' "$p" </dev/null | while IFS= read -r h; do
      emit LEAD REACT-SEC-01 "$p:$h" "compare with the patched versions"; done
  done
fi

heading "REACT-SEC-03" "Server Functions need auth and validation in their own body"
if [ "$RSC" -eq 0 ] && [ "$RR_FW" -eq 0 ]; then na REACT-SEC-03 "no Server Functions (no RSC) and no React Router framework mode"
else
  { "${CODE[@]}" "^['\"]use server['\"]" "$@"; [ "$RR_FW" -eq 1 ] && "${CODE[@]}" '^export (async )?function (action|loader)\b' "$@"; } </dev/null |
  while IFS= read -r h; do
    f="${h%%:*}"
    if d="$(defended_by "$f" 'auth\(|getSession|verifySession|currentUser|requireUser|\.parse\(|safeParse\(')"; then
      emit DEFENDED REACT-SEC-03 "$h" "auth/validation call in $d"
    else emit LEAD REACT-SEC-03 "$h" "no auth or schema call found"; fi
  done
  "${CODE[@]}" 'String\(|\.toString\(\)' $("${CODE[@]}" -l "^['\"]use server['\"]" "$@" </dev/null) </dev/null 2>/dev/null |
    while IFS= read -r h; do emit LEAD REACT-SEC-02 "$h" "stringified argument (CVE-2025-55183 precondition)"; done
fi

heading "REACT-SEC-07" "Server data passed whole to Client Components"
if [ "$RSC" -eq 0 ]; then na REACT-SEC-07 "no RSC: 'use client' is inert and no server props are serialized"
else
  echo "READ      REACT-SEC-07  each 'use client' component's props: DTO or DB row?"
  "${CODE[@]}" -l "^['\"]use client['\"]" "$@" </dev/null | sed 's/^/          /'
  "${CODE[@]}" -q "from ['\"]server-only['\"]|taintObjectReference|taintUniqueValue" "$@" </dev/null \
    || echo "LEAD      REACT-SEC-07  (project)  no server-only import and no taint call found"
fi

# ---------------------------------------------------------------- Next.js / router
heading "REACT-SEC-04" "middleware as the only authorization layer"
if [ "$NEXT" -eq 0 ]; then na REACT-SEC-04 "not Next.js"
else
  mw="$(rg --files --no-messages -g '{src/,}{middleware,proxy}.{ts,js}' . </dev/null)"
  if [ -z "$mw" ]; then na REACT-SEC-04 "no middleware/proxy file"
  else echo "READ      REACT-SEC-04  $mw  — confirm every protected handler checks the session again"; fi
fi

heading "REACT-SEC-05" "framework-internal headers and the CDN cache"
if [ "$NEXT" -eq 0 ] && [ "$RR_FW" -eq 0 ]; then na REACT-SEC-05 "no SSR framework that reads internal headers"
else echo "READ      REACT-SEC-05  CDN config: which request headers reach origin, and the cache key"; fi

heading "REACT-SEC-06" "Host / X-Forwarded-Host used to build URLs; headers forwarded in middleware"
"${CODE[@]}" 'NextResponse\.next\(\s*\{\s*headers' "$@" </dev/null | while IFS= read -r h; do
  emit LEAD REACT-SEC-06 "$h" "pass { request: { headers } } instead"; done
"${CODE[@]}" -i 'x-forwarded-host' "$@" </dev/null | while IFS= read -r h; do
  if rg -q --no-messages "setHeader\(['\"]Location|statusCode = 30[1278]|\bredirect\(" "${h%%:*}" </dev/null; then
    emit LEAD REACT-SEC-06 "$h" "file also redirects; trusted only if the proxy overwrites the header"
  else emit DEFENDED REACT-SEC-06 "$h" "forwarded or compared, no redirect in this file"; fi
done
"${CODE[@]}" '`https?://\$\{[^}]*(headers\.host|headers\[.host.\]|headers\.get\(.host.\)|[Hh]ostHeader)' "$@" </dev/null | while IFS= read -r h; do
  if has "$h" 'new URL\(\s*(req|request)\.url'; then
    emit DEFENDED REACT-SEC-06 "$h" "parses the request's own URL; check where the result is used"
  else emit LEAD REACT-SEC-06 "$h" "absolute URL built from Host"; fi
done

# ---------------------------------------------------------------- DOM
heading "REACT-SEC-08" "object spread on a DOM element"
"${JSX[@]}" '<[a-z][a-z0-9]*\b[^>]*\{\.\.\.[A-Za-z_$][A-Za-z0-9_$.]*\}' "$@" </dev/null | while IFS= read -r h; do
  f="${h%%:*}"
  if rg -q --no-messages "from ['\"]react-markdown['\"]|node: _?node" "$f" </dev/null; then
    emit DEFENDED REACT-SEC-08 "$h" "react-markdown renderer props are already filtered"
  elif rg -q --no-messages '\b(useLinkProps|linkOptions)\(' "$f" </dev/null; then
    emit DEFENDED REACT-SEC-08 "$h" "router-built link props"
  elif has "$h" '\{\.\.\.(props|rest|others|restProps|delegated)\}'; then
    emit DEFENDED REACT-SEC-08 "$h" "forwards the component's own props; a finding only if a caller passes network data"
  else emit LEAD REACT-SEC-08 "$h" "trace the spread value; network data is a finding"; fi
done

heading "REACT-SEC-09" "URL sinks from expressions"
URL_DEF='\.protocol\b|isSafe[A-Za-z]*\(|sanitize[A-Za-z]*(Url|Href|Redirect|Path)\(|createObjectURL|\b(build|to)[A-Za-z]*Url\('
{ "${JSX[@]}" '<(a|iframe|form|button|object|embed|area|base)\b[^>]*\b(href|src|action|formAction|data)=\{' "$@"
  "${CODE[@]}" 'window\.location(\.href)?\s*=[^=]|\blocation\.href\s*=[^=]|location\.(assign|replace)\(|window\.open\(' "$@"; } </dev/null |
while IFS= read -r h; do
  has "$h" '=\{`[#/]|=\{["'\''][#/]|window\.open\(\s*["'\'']' && continue
  f="${h%%:*}"
  if d="$(defended_by "$f" "$URL_DEF")"; then emit DEFENDED REACT-SEC-09 "$h" "URL check or safe builder in $d"
  else emit LEAD REACT-SEC-09 "$h" "no scheme allowlist found"; fi
done

heading "REACT-SEC-10" "HTML sinks"
"${CODE[@]}" 'dangerouslySetInnerHTML|\.innerHTML\s*=[^=]|\.outerHTML\s*=[^=]|insertAdjacentHTML' "$@" </dev/null | while IFS= read -r h; do
  f="${h%%:*}"
  if d="$(defended_by "$f" 'DOMPurify|sanitize[A-Za-z]*\(|purif[a-z]*\(')"; then
    emit DEFENDED REACT-SEC-10 "$h" "sanitizer in $d; confirm nothing transforms its output before the sink"
  else emit LEAD REACT-SEC-10 "$h" "no sanitizer found"; fi
done

heading "REACT-SEC-11" "markdown renderers"
"${CODE[@]}" '<ReactMarkdown\b|\bmarked(\.parse)?\(|markdownit\(|rehype-raw|rehypeRaw|allowDangerousHtml' "$@" </dev/null | while IFS= read -r h; do
  f="${h%%:*}"
  if has "$h" 'rehype-raw|rehypeRaw|allowDangerousHtml'; then
    emit LEAD REACT-SEC-11 "$h" "raw HTML enabled"
  elif ! rg -q --no-messages "from ['\"](react-markdown|marked|markdown-it)['\"]" "$f" </dev/null; then
    continue  # a wrapper's call site; the renderer file is reported once
  elif d="$(defended_by "$f" 'urlTransform|transformImageUri|\bimg\s*:')"; then
    emit DEFENDED REACT-SEC-11 "$h" "image/url restriction in $d"
  else emit LEAD REACT-SEC-11 "$h" "images and links load any https host"; fi
done

heading "REACT-SEC-12" "CSS from input; secrets in data-*"
"${JSX[@]}" 'style=\{\{[^}]*(props|params|searchParams|query|user|theme)\.' "$@" </dev/null | while IFS= read -r h; do
  emit LEAD REACT-SEC-12 "$h" "style value from input"; done
"${JSX[@]}" '\bdata-(token|uid|user-?id|email|role|session|secret)=' "$@" </dev/null | while IFS= read -r h; do
  emit LEAD REACT-SEC-12 "$h" "secret-like value in the DOM"; done

heading "REACT-SEC-13" "state serialized into a script"
"${CODE[@]}" 'JSON\.stringify\(' "$@" </dev/null | rg --no-messages '__html|<script' | while IFS= read -r h; do
  emit LEAD REACT-SEC-13 "$h" "JSON.stringify does not escape </script>"; done

heading "REACT-SEC-14" "app-level CSP / Trusted Types"
csp="$(rg -l -i --no-messages "${EXCL[@]}" -g '!src/**' 'content-security-policy|require-trusted-types-for' . </dev/null)"
if [ -n "$csp" ]; then printf 'DEFENDED  REACT-SEC-14  %s  [CSP declared outside src/; check it is the app response, not one frame]\n' "$(echo $csp)"
else echo "LEAD      REACT-SEC-14  (project)  no CSP or Trusted Types outside src/ (server, index.html, config); infra may still set it"; fi

heading "REACT-SEC-15" "privileged one-click flows"
echo "READ      REACT-SEC-15  no probe; read the privileged flows (OAuth consent, connect, delete account, approve payment):"
rg --files --no-messages "${EXCL[@]}" "$@" </dev/null | rg -i '(oauth|consent|authori[sz]e|delete-?account|billing|payment|approv)[^/]*\.(tsx|jsx)$' | head -n 30 | sed 's/^/          /'

# ---------------------------------------------------------------- tooling
heading "REACT-SEC-16" "dev server bound to the network"
if [ "$VITE" -eq 0 ]; then na REACT-SEC-16 "no Vite"
else
  rg -n --no-messages -g 'vite.config.*' -g 'package.json' -g '!node_modules' --max-depth 3 'host:\s*(true|.0\.0\.0\.0.)|vite[^"]*--host\b' . </dev/null |
    while IFS= read -r h; do emit LEAD REACT-SEC-16 "$h" "dev server reachable from the network"; done
fi

heading "REACT-SEC-17" "install-time supply chain"
tracked="$(git -C "$ROOT" ls-files </dev/null 2>/dev/null)"
if has "$tracked" '(^|/)(package-lock\.json|bun\.lockb?|pnpm-lock\.yaml|yarn\.lock)$'; then
  echo "DEFENDED  REACT-SEC-17  (project)  lockfile tracked"
else echo "LEAD      REACT-SEC-17  (project)  no lockfile tracked"; fi
if [ "$PM" = bun ]; then
  echo "DEFENDED  REACT-SEC-17  (project)  Bun runs dependency install scripts only for trustedDependencies"
elif ! rg -q --no-messages 'ignore-scripts\s*=\s*true' .npmrc "$ROOT/.npmrc" </dev/null; then
  echo "LEAD      REACT-SEC-17  (project)  $PM runs dependency install scripts; no ignore-scripts"
fi
ci=(); for c in "$ROOT/.github" "$ROOT/.gitlab-ci.yml" "$ROOT/ci"; do [ -e "$c" ] && ci+=("$c"); done
while IFS= read -r d; do ci+=("$d"); done < <(rg --files --no-messages -g 'Dockerfile*' -g '!node_modules' --max-depth 3 . </dev/null)
if [ ${#ci[@]} -eq 0 ]; then echo "READ      REACT-SEC-17  (project)  no CI config or Dockerfile found under $ROOT"
else
  rg -nH --no-messages '^[^#]*\b(npm (install|i)|bun install|pnpm install|yarn install)\b' "${ci[@]}" </dev/null | while IFS= read -r h; do
    if has "$h" '--frozen-lockfile|--immutable|--ci\b'; then emit DEFENDED REACT-SEC-17 "$h" "frozen install"
    else emit LEAD REACT-SEC-17 "$h" "install not frozen"; fi
  done
  rg -nH --no-messages '\bnpm ci\b' "${ci[@]}" </dev/null | while IFS= read -r h; do emit DEFENDED REACT-SEC-17 "$h" "npm ci"; done
fi
exit 0
