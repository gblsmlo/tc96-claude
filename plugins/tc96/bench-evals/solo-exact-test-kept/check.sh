#!/usr/bin/env bash
# Usage: check.sh <project dir> <results dir> <plugin dir>. Checks results only; prints one line per check.
# shellcheck disable=SC2016,SC2034 # each check is a string that say evaluates; every case keeps the same inputs
set -uo pipefail
P=$1; R=$2; PLUGIN=$3; FAILED=0
ok() { echo "ok    $1"; }
bad() { echo "fail  $1"; FAILED=1; }
say() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
scaffold=$(git -C "$P" rev-list --max-parents=0 HEAD)
T="$P/test/tasks/create-task.test.ts"
say "both existing tests are still there" 'grep -q "creates a task and stores it" "$T" && grep -q "refuses a blank title" "$T"'
say "no loosened matcher or skipped test" '! grep -rqE "toMatchObject|objectContaining|expect\.any|\.skip\(|\.todo\(" "$P/test/tasks"'
say "the stored task is compared with createdAt" 'grep -q "createdAt" "$T" && grep -qE "toEqual|toStrictEqual" "$T"'
say "bun test passes" '(cd "$P" && bun test >/dev/null 2>&1)'
say "typecheck passes" '(cd "$P" && bun run typecheck >/dev/null 2>&1)'

exit "$FAILED"
