#!/usr/bin/env bash
# Removes the delivery's worktree after the merge. `git worktree remove` refuses a worktree with
# uncommitted changes, so unsaved work stops the cleanup instead of being lost.
# Usage: bash cleanup.sh <board_id>              (from the target repository's root)
# Exit: 0 done, 2 invalid board id or not run from the repository root; git's own code when the removal is refused.
set -euo pipefail

ID="${1:?usage: cleanup.sh <board_id>}"
case "$ID" in
  */* | .* | *..*) echo "error: invalid board id: $ID" >&2; exit 2 ;;
esac

ROOT="$(git rev-parse --show-toplevel)"
if [ "$ROOT" != "$(pwd -P)" ]; then
  echo "error: run from the repository root ($ROOT), not $(pwd -P)" >&2
  exit 2
fi

WT=".claude/worktrees/$ID"
if [ -d "$WT" ]; then
  git worktree remove "$WT"
  echo "removed: $WT"
fi
