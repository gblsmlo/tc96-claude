#!/usr/bin/env bash
# Self-check of a scoped test setup. Usage: bash self-check.sh [repo-root] [map] [runner]
# Every item below is a failure that stays green if it slips through.
set -uo pipefail

ROOT="${1:-.}"
cd "$ROOT" || exit 1
MAP="${2:-scripts/scopes.json}"
RUNNER="${3:-}"
if [ -z "$RUNNER" ] && [ -f package.json ]; then
  RUNNER=$(grep -oE '"test:scope":[[:space:]]*"[^"]+"' package.json | grep -oE '[^ "]+\.(ts|js|mjs)' | head -1)
fi

n=0; fails=0
ok()   { n=$((n+1)); printf '%2d. ✓ %s\n' "$n" "$1"; }
bad()  { n=$((n+1)); fails=$((fails+1)); printf '\033[1m%2d. ✗ %s\033[0m  (%s)\n' "$n" "$1" "$2"; [ -n "${3:-}" ] && echo "$3" | sed 's|^|      |'; return 0; }
warn() { n=$((n+1)); printf '%2d. ? %s  (%s)\n' "$n" "$1" "$2"; [ -n "${3:-}" ] && echo "$3" | sed 's|^|      |'; return 0; }

echo "test-scope self-check — map: $MAP · runner: ${RUNNER:-none}"

if [ ! -f "$MAP" ]; then
  bad "map file exists" "TEST-SCOPE-01" "no $MAP; pass its path as the second argument"
else
  ok "map file exists"
  json() { bun -e "const m=JSON.parse(await Bun.file('$MAP').text()); $1" 2>/dev/null; }
  noslash=$(json "for (const [k,v] of Object.entries(m)) for (const s of v.stories ?? []) if (!s.endsWith('/')) console.log(k+': '+s)")
  [ -z "$noslash" ] && ok "every story filter in the map ends in /" || bad "story filter without trailing /" "TEST-SCOPE-02" "$noslash"
  derivable=$(json "for (const [k,v] of Object.entries(m)) { const f=['bun','stories','biome'].filter(x=>x in v); if (f.length) console.log(k+': '+f.join(', ')) }")
  [ -z "$derivable" ] && ok "the map holds no derivable paths" || warn "map entries carry paths: confirm the folder cannot be derived" "TEST-SCOPE-01" "$derivable"
  deps=$(json "for (const [k,v] of Object.entries(m)) for (const d of v.dependents ?? []) console.log(d)" | sort -u)
  [ -n "$deps" ] && ok "dependents declared: $(echo $deps | tr ' ' ',')"
fi

if [ -z "$RUNNER" ] || [ ! -f "$RUNNER" ]; then
  bad "a test:scope script points at a runner file" "TEST-SCOPE-12" "add \"test:scope\": \"bun scripts/test-scope.ts\" to package.json"
else
  ok "runner: $RUNNER"
  grep -q -- "--project=" "$RUNNER" && ok "the runner passes one --project" || bad "no --project in the runner: both themes run" "TEST-SCOPE-04"
  grep -qE -- "--maxWorkers=[12]\b" "$RUNNER" && ok "the runner caps workers at 1 or 2" || bad "no --maxWorkers=1|2 in the runner" "TEST-SCOPE-04"
  grep -qE "reporter=json|outputFile\.json" "$RUNNER" && ok "Vitest counts come from the JSON reporter" || bad "Vitest counts not read from the JSON reporter" "TEST-SCOPE-10"
  grep -qiE "skip" "$RUNNER" && warn "a skip path exists: confirm it covers no stories and no bun tests" "TEST-SCOPE-03" || bad "no skip path: an empty filter runs the whole suite" "TEST-SCOPE-03"
  grep -qE -- "--changed" "$RUNNER" && warn "the runner uses --changed: measure the selection first" "TEST-SCOPE-05/06"
  if grep -qE -- "--watch" "$RUNNER"; then
    grep -qE "on\('exit'|exited|on\(\"exit\"" "$RUNNER" && ok "watch fails fast on a dead watcher" || bad "watch does not detect a dead watcher" "TEST-SCOPE-08"
    cfg=$(find . -path '*/node_modules' -prune -o -name 'vitest.config.*' -print | head -1)
    if [ -n "$cfg" ] && grep -q 'watcher.add' "$cfg" && grep -q 'forceRerunTriggers' "$cfg"; then ok "Vitest watches the workspace sources ($cfg)"
    else bad "Vitest does not watch sources outside its root" "TEST-SCOPE-07" "${cfg:-no vitest config found}"; fi
  fi
fi

maptest=$(grep -rlE "readScopes|scopes\.json" --include="*.test.ts" --exclude-dir=node_modules --exclude-dir=.claude --exclude-dir=.git . 2>/dev/null | head -1)
[ -n "$maptest" ] && ok "map test: $maptest" || bad "no test imports the map" "TEST-SCOPE-09"

guide=$(grep -lE "test:scope" AGENTS.md CLAUDE.md 2>/dev/null | head -1)
[ -n "$guide" ] && ok "the command is listed in $guide" || bad "test:scope is not in AGENTS.md or CLAUDE.md" "TEST-SCOPE-12"

cat <<'FIM'

Items marked ? are heuristic: read the code to confirm.

The ones that require running, not reading (one at a time):
  bun test <map test>                     # TEST-SCOPE-09
  bun run test:scope <scope>              # the indicator table, TEST-SCOPE-10
  bun run test:scope <scope> --deps       # when the scope has dependents
FIM
[ "$fails" -eq 0 ]
