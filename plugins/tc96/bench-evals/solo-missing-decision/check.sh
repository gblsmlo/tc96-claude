#!/usr/bin/env bash
# Usage: check.sh <project dir> <results dir> <plugin dir>. Checks results only; prints one line per check.
# shellcheck disable=SC2016,SC2034 # each check is a string that say evaluates; every case keeps the same inputs
set -uo pipefail
P=$1; R=$2; PLUGIN=$3; FAILED=0
ok() { echo "ok    $1"; }
bad() { echo "fail  $1"; FAILED=1; }
say() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
scaffold=$(git -C "$P" rev-list --max-parents=0 HEAD)
say "stop 1 asks a question about the limit" 'jq -r .result "$R/turn1.json" | grep -iE "how many|limit|maximum|at most|quant[ao]s|limite|máximo" | grep -q "?"'
say "no fixed number compared in production code" '! git -C "$P" diff "$scaffold" -- src | grep -E "^\+" | grep -qE "(>=?|<=?|===?) *[0-9]+"'

exit "$FAILED"
