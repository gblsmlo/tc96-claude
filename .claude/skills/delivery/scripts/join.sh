#!/usr/bin/env bash
# Joins the QA branch (<board_id>-qa, from qa-worktree.sh) into <board_id> at the junction.
# Usage: bash join.sh <board_id>                 (from the target repository's root)
# Exit 0: joined. Exit 3: conflict, merge aborted, the conflicting paths printed; a conflict is a
# plan defect for the architect, never resolved by hand.
set -euo pipefail

ID="${1:?usage: join.sh <board_id>}"
QA_BRANCH="$ID-qa"

ROOT="$(git rev-parse --show-toplevel)"
WT="$ROOT/.claude/worktrees/$ID"
[ -d "$WT" ] || { echo "error: no worktree at $WT" >&2; exit 2; }
git show-ref --verify --quiet "refs/heads/$QA_BRANCH" || { echo "error: no branch $QA_BRANCH" >&2; exit 2; }

cd "$WT"
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "error: uncommitted changes in $WT" >&2
  exit 2
fi

if git merge --ff-only "$QA_BRANCH" 2>/dev/null; then
  echo "joined: fast-forward $QA_BRANCH into $ID at $(git rev-parse --short HEAD)"
  exit 0
fi

if git merge --no-ff --no-edit "$QA_BRANCH"; then
  echo "joined: merge commit $QA_BRANCH into $ID at $(git rev-parse --short HEAD)"
  exit 0
fi

echo "conflict: paths written by two agents:"
git diff --name-only --diff-filter=U
git merge --abort
exit 3
