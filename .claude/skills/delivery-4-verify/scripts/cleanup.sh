#!/usr/bin/env bash
# Removes the delivery's worktrees and the local QA branch after the merge. `git worktree remove`
# refuses a worktree with uncommitted changes, so unsaved work stops the cleanup instead of
# being lost.
# Usage: bash cleanup.sh <board_id>              (from the target repository's root)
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

for wt in ".claude/worktrees/$ID-qa" ".claude/worktrees/$ID"; do
  if [ -d "$wt" ]; then
    git worktree remove "$wt"
    echo "removed: $wt"
  fi
done

# The QA branch was merged into <board_id>, which the squash merge may not record as merged
# into the default branch, so `-d` would refuse it.
if git show-ref --verify --quiet "refs/heads/$ID-qa"; then
  if git merge-base --is-ancestor "refs/heads/$ID-qa" "refs/heads/$ID"; then
    git branch -D "$ID-qa"
    echo "deleted: $ID-qa"
  else
    echo "kept: $ID-qa has commits not joined into $ID" >&2
  fi
fi
