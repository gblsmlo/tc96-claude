#!/usr/bin/env bash
# Removes the delivery's worktrees and the local QA branch after the merge. `git worktree remove`
# refuses a worktree with uncommitted changes, so unsaved work stops the cleanup instead of
# being lost.
# Usage: bash cleanup.sh <key>                   (from the target repository's root)
set -euo pipefail

KEY="${1:?usage: cleanup.sh <key>}"
case "$KEY" in
  */* | .* | *..* | *[A-Z]*) echo "error: the key is the issue key in lowercase: $KEY" >&2; exit 2 ;;
esac

ROOT="$(git rev-parse --show-toplevel)"
if [ "$ROOT" != "$(pwd -P)" ]; then
  echo "error: run from the repository root ($ROOT), not $(pwd -P)" >&2
  exit 2
fi

for wt in ".claude/worktrees/delivery-$KEY-qa" ".claude/worktrees/delivery-$KEY"; do
  if [ -d "$wt" ]; then
    git worktree remove "$wt"
    echo "removed: $wt"
  fi
done

# The QA branch was merged into factory/<key>, which the squash merge may not record as merged
# into the default branch, so `-d` would refuse it.
if git show-ref --verify --quiet "refs/heads/factory/$KEY-qa"; then
  if git merge-base --is-ancestor "factory/$KEY-qa" "factory/$KEY"; then
    git branch -D "factory/$KEY-qa"
    echo "deleted: factory/$KEY-qa"
  else
    echo "kept: factory/$KEY-qa has commits not joined into factory/$KEY" >&2
  fi
fi
