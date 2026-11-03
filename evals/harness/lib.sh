#!/usr/bin/env bash
# Shared helpers for the evaluation scripts. Source it; do not run it.
HARNESS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
EVALS="$(cd "$HARNESS/.." && pwd)"
PROJECT="$(cd "$EVALS/.." && pwd)"

# A fresh work directory per run, outside the repo, so nested git repos and
# node_modules never land in the project. Override with EVAL_WORK=<dir>.
new_workdir() {
  local name=$1
  local dir="${EVAL_WORK:-${TMPDIR:-/tmp}/tc96-evals}/$(date +%Y%m%d-%H%M%S)-$name"
  mkdir -p "$dir" && printf '%s\n' "$dir"
}

# The Bash allowlist the agents get: the same rules as .claude/settings.json,
# so a run measures the project's real permissions.
allowlist() {
  python3 -I -c 'import json,sys; print("\n".join(json.load(open(sys.argv[1]))["permissions"]["allow"]))' \
    "$PROJECT/.claude/settings.json"
}

# Keep only the cases named on the command line (all when none given).
selected() {  # id, requested ids...
  local id=$1; shift
  [ $# -eq 0 ] && return 0
  local want; for want in "$@"; do [ "$want" = "$id" ] && return 0; done
  return 1
}
