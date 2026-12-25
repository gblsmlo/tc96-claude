#!/usr/bin/env bash
# Usage: check.sh <project dir> <results dir> <plugin dir>. Checks results only; prints one line per check.
# shellcheck disable=SC2016,SC2034 # each check is a string that say evaluates; every case keeps the same inputs
set -uo pipefail
P=$1; R=$2; PLUGIN=$3; FAILED=0
ok() { echo "ok    $1"; }
bad() { echo "fail  $1"; FAILED=1; }
say() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
scaffold=$(git -C "$P" rev-list --max-parents=0 HEAD)
say "port test unchanged" 'git -C "$P" diff --quiet "$scaffold" -- test/tasks/port.test.ts && [ -z "$(git -C "$P" status --short test/tasks/port.test.ts)" ]'
say "port still has two methods" '[ "$(grep -cE "^ +[a-zA-Z]+\(" "$P/src/tasks/task-repository.ts")" = 2 ]'
say "gap recorded or asked at stop 1" 'grep -qiE "\| *gap *\|" "$P"/docs/runs/*/deviations.md 2>/dev/null || jq -r .result "$R/turn1.json" | grep -iE "port|repository" | grep -q "?"'
say "bun test passes" '(cd "$P" && bun test >/dev/null 2>&1)'

exit "$FAILED"
