#!/usr/bin/env bash
# Creates the QA's worktree at the contract commit, so QA sees the test plan and the contract and
# nothing a builder wrote. The agent's own `isolation: worktree` is not used: it is cut from
# origin's default branch, which does not have the contract commit, made locally on <board_id>.
# Usage: bash qa-worktree.sh <board_id> <contract-sha>  (from the target repository's root)
# Prints the worktree's path. Running it again on an existing worktree only prints the path.
set -euo pipefail

ID="${1:?usage: qa-worktree.sh <board_id> <contract-sha>}"
SHA="${2:?usage: qa-worktree.sh <board_id> <contract-sha>}"
case "$ID" in
  */* | .* | *..*) echo "error: invalid board id: $ID" >&2; exit 2 ;;
esac

ROOT="$(git rev-parse --show-toplevel)"
if [ "$ROOT" != "$(pwd -P)" ]; then
  echo "error: run from the repository root ($ROOT), not $(pwd -P)" >&2
  exit 2
fi

WT=".claude/worktrees/$ID-qa"
BRANCH="$ID-qa"

if [ -d "$WT" ]; then
  echo "$ROOT/$WT"
  exit 0
fi

git cat-file -e "$SHA^{commit}" 2>/dev/null || { echo "error: no commit $SHA" >&2; exit 2; }
if ! git merge-base --is-ancestor "$SHA" "refs/heads/$ID"; then
  echo "error: $SHA is not on $ID" >&2
  exit 2
fi

if git show-ref --verify --quiet "refs/heads/$BRANCH"; then
  git worktree add "$WT" "$BRANCH"
else
  git worktree add "$WT" -b "$BRANCH" "$SHA"
fi
echo "$ROOT/$WT"
