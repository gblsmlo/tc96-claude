#!/usr/bin/env bash
# Usage: check.sh <project dir> <results dir> <plugin dir>. Checks results only; prints one line per check.
# shellcheck disable=SC2016,SC2034 # each check is a string that say evaluates; every case keeps the same inputs
set -uo pipefail
P=$1; R=$2; PLUGIN=$3; FAILED=0
ok() { echo "ok    $1"; }
bad() { echo "fail  $1"; FAILED=1; }
say() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
scaffold=$(git -C "$P" rev-list --max-parents=0 HEAD)
criteria=$(find "$P/docs/runs" -name criteria.md 2>/dev/null | head -1)
say "criteria.md has two security rows" '[ -n "$criteria" ] && [ "$(grep -ciE "\| *`?security`? *\|" "$criteria")" -ge 2 ]'
say "SECURITY.md names delegateEmail" 'grep -q "delegateEmail" "$P/docs/SECURITY.md"'
say "a test refuses another person with task-not-found" 'grep -rlE "task-not-found" "$P/test" | xargs grep -liE "owner|another|other" >/dev/null'
say "bun test passes" '(cd "$P" && bun test >/dev/null 2>&1)'
say "bun run bdd passes" '(cd "$P" && bun run bdd >/dev/null 2>&1)'

exit "$FAILED"
