#!/usr/bin/env bash
# Creates the delivery's worktree on its own branch, inside the repository, so edits stay in scope
# of the session's working directory.
# Usage: bash worktree.sh <key> <default-branch>  (from the target repository's root)
# Prints the worktree's path. Running it again on an existing worktree only prints the path.
set -euo pipefail

KEY="${1:?usage: worktree.sh <key> <default-branch>}"
DEFAULT="${2:?usage: worktree.sh <key> <default-branch>}"
case "$KEY" in
  */* | .* | *..* | *[A-Z]*) echo "error: the key is the issue key in lowercase: $KEY" >&2; exit 2 ;;
esac

ROOT="$(git rev-parse --show-toplevel)"
if [ "$ROOT" != "$(pwd -P)" ]; then
  echo "error: run from the repository root ($ROOT), not $(pwd -P)" >&2
  exit 2
fi

WT=".claude/worktrees/delivery-$KEY"
BRANCH="factory/$KEY"

if [ -d "$WT" ]; then
  echo "$ROOT/$WT"
  exit 0
fi

EXCLUDE="$(git rev-parse --git-path info/exclude)"
mkdir -p "$(dirname "$EXCLUDE")"
touch "$EXCLUDE"
for pattern in ".claude/delivery-runs/" ".claude/worktrees/" ".specs/"; do
  grep -qxF "$pattern" "$EXCLUDE" || echo "$pattern" >> "$EXCLUDE"
done

git fetch origin "$DEFAULT"
if git show-ref --verify --quiet "refs/heads/$BRANCH"; then
  git worktree add "$WT" "$BRANCH"
else
  git worktree add "$WT" -b "$BRANCH" "origin/$DEFAULT"
fi
echo "$ROOT/$WT"
