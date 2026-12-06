#!/usr/bin/env bash
# Creates the QA's worktree at the contract commit, so QA sees the contract files and nothing a
# builder wrote. The agent's own `isolation: worktree` is not used: it is cut from origin's
# default branch, which does not have the contract commit, made locally on factory/<key>.
# Usage: bash qa-worktree.sh <key> <contract-sha>  (from the target repository's root)
# Prints the worktree's path. Running it again on an existing worktree only prints the path.
set -euo pipefail

KEY="${1:?usage: qa-worktree.sh <key> <contract-sha>}"
SHA="${2:?usage: qa-worktree.sh <key> <contract-sha>}"
case "$KEY" in
  */* | .* | *..* | *[A-Z]*) echo "error: the key is the issue key in lowercase: $KEY" >&2; exit 2 ;;
esac

ROOT="$(git rev-parse --show-toplevel)"
if [ "$ROOT" != "$(pwd -P)" ]; then
  echo "error: run from the repository root ($ROOT), not $(pwd -P)" >&2
  exit 2
fi

WT=".claude/worktrees/delivery-$KEY-qa"
BRANCH="factory/$KEY-qa"

if [ -d "$WT" ]; then
  echo "$ROOT/$WT"
  exit 0
fi

git cat-file -e "$SHA^{commit}" 2>/dev/null || { echo "error: no commit $SHA" >&2; exit 2; }
if ! git merge-base --is-ancestor "$SHA" "factory/$KEY"; then
  echo "error: $SHA is not on factory/$KEY" >&2
  exit 2
fi

if git show-ref --verify --quiet "refs/heads/$BRANCH"; then
  git worktree add "$WT" "$BRANCH"
else
  git worktree add "$WT" -b "$BRANCH" "$SHA"
fi
echo "$ROOT/$WT"
