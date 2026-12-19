#!/usr/bin/env bash
# Discovery step of test-scope: what a scoped runner has to work with. Usage: bash discover.sh [repo-root]
set -uo pipefail

ROOT="${1:-.}"
cd "$ROOT" || exit 1
prune=(-path '*/node_modules' -prune -o -path './.git' -prune -o -path './.claude' -prune -o)

echo "== Vitest configs and projects"
find . "${prune[@]}" -name 'vitest.config.*' -print | while read -r cfg; do
  echo "  $cfg"
  grep -oE "storybookProject\([[:space:]]*'[^']+'" "$cfg" | sed -E "s/.*'([^']+)'/    project: \1/" | sort -u
  grep -q 'watcher.add' "$cfg" && echo "    watches extra sources: yes" || echo "    watches extra sources: no (TEST-SCOPE-07)"
  grep -q 'maxWorkers' "$cfg" && grep -oE 'maxWorkers:[[:space:]]*[0-9]+' "$cfg" | sed 's/^/    /'
done

echo
echo "== Story roots (files per folder, top 12)"
find . "${prune[@]}" -name '*.stories.tsx' -print | awk -F/ 'NF>5{print $2"/"$3"/"$4"/"$5} NF<=5{print $2"/"$3}' | sort | uniq -c | sort -rn | head -12
total_stories=$(find . "${prune[@]}" -name '*.stories.tsx' -print | wc -l)
echo "  total story files: $total_stories"

echo
echo "== Modules the stories import most (barrels make graph selection broad, TEST-SCOPE-05)"
find . "${prune[@]}" \( -name '*.stories.tsx' -o -name '*.stories.ts' \) -print0 \
  | xargs -0 grep -hoE "from '@[^']+'" 2>/dev/null | sort | uniq -c | sort -rn | head -10

echo
echo "== bun test files per root (top 8)"
find . "${prune[@]}" \( -name '*.test.ts' -o -name '*.test.tsx' \) -print | awk -F/ 'NF>5{print $2"/"$3"/"$4"/"$5} NF<=5{print $2"/"$3}' | sort | uniq -c | sort -rn | head -8

echo
echo "== Existing scoped runner"
[ -f package.json ] && grep -nE '"test:scope"|"test:[a-z-]+":' package.json | sed 's/^/  /'
for f in scripts/scopes.json scripts/test-scope.ts; do [ -f "$f" ] && echo "  found $f"; done
grep -lE 'test:scope' AGENTS.md CLAUDE.md 2>/dev/null | sed 's/^/  listed in /'

echo
echo "== inotify budget (watch mode, TEST-SCOPE-08)"
if [ -r /proc/sys/fs/inotify/max_user_watches ]; then
  limit=$(cat /proc/sys/fs/inotify/max_user_watches)
  used=0; top=""
  for p in /proc/[0-9]*; do
    c=$(cat "$p"/fdinfo/* 2>/dev/null | grep -c '^inotify wd')
    [ "$c" -gt 0 ] || continue
    used=$((used + c))
    [ "$c" -gt 1000 ] && top="$top\n    $c $(cat "$p"/comm 2>/dev/null)"
  done
  echo "  limit $limit, in use $used ($(( used * 100 / limit ))%)"
  [ -n "$top" ] && printf "  heavy holders:%b\n" "$top"
  [ $(( used * 100 / limit )) -ge 90 ] && echo "  ✗ under 10% free: watch mode will hit ENOSPC (doc § 5.2)"
else
  echo "  not Linux: check the watcher limits of this OS"
fi
