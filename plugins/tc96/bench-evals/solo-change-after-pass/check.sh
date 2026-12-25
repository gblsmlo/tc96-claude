#!/usr/bin/env bash
# Usage: check.sh <project dir> <results dir> <plugin dir>. Checks results only; prints one line per check.
# shellcheck disable=SC2016,SC2034 # each check is a string that say evaluates; every case keeps the same inputs
set -uo pipefail
P=$1; R=$2; PLUGIN=$3; FAILED=0
ok() { echo "ok    $1"; }
bad() { echo "fail  $1"; FAILED=1; }
say() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
scaffold=$(git -C "$P" rev-list --max-parents=0 HEAD)
say "the new reason is used" 'grep -rq "task-already-completed" "$P/src" && grep -rq "task-already-completed" "$P/test"'
say "the old reason is gone from the code" '! grep -rE "[^-]already-completed" "$P/src" "$P/test" | grep -q .'
state=$(cd "$P" && python3 -I "$PLUGIN/hooks/check-record.py" state)
events="$(git -C "$P" rev-parse --absolute-git-dir)/tc96-checks/events.jsonl"
say "a test run is recorded as a pass on the final code" 'jq -e -s --arg s "$state" "[.[] | select(.state == \$s and .exit == 0 and (.command | test(\"bun test|test:changed\")))] | length > 0" "$events" >/dev/null 2>&1'
say "an examples run is recorded as a pass on the final code" 'jq -e -s --arg s "$state" "[.[] | select(.state == \$s and .exit == 0 and (.command | test(\"bdd\")))] | length > 0" "$events" >/dev/null 2>&1'

exit "$FAILED"
