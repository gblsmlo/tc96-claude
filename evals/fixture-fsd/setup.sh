#!/usr/bin/env bash
# Builds the FSD evaluation fixture: an FSD v2.1 tree with seeded violations, as a git repo
# with two commits — "baseline" and "feat(share-post): add share button to home" (the diff that
# frontend-sliced-review must block) — plus a copy of this project's .claude/ and bun install.
# Usage: bash evals/fixture-fsd/setup.sh <dest-dir>
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; PROJECT="$(cd "$HERE/../.." && pwd)"
DEST="${1:?usage: setup.sh <dest-dir>}"
[ -e "$DEST" ] && { echo "destination already exists: $DEST" >&2; exit 1; }
mkdir -p "$DEST"; cp -r "$HERE/base/." "$DEST/"; cp -r "$PROJECT/.claude" "$DEST/.claude"
cd "$DEST"
printf 'node_modules\n.react-audit\n.claude/worktrees\n.claude/agent-memory\n' > .gitignore
git init -q -b main
G=(git -c user.email=eval@local -c user.name=eval -c commit.gpgsign=false)
git add -A && "${G[@]}" commit -qm "baseline"
"${G[@]}" am -q "$HERE/commit-2-share-post.patch"
bun install --frozen-lockfile --silent >/dev/null
echo "$DEST"
