#!/usr/bin/env bash
# Usage: scaffold.sh <workdir>. Builds <workdir>/repo (Lemind at the case commit) and <workdir>/run (the run inputs).
set -euo pipefail
CASE="$(cd "$(dirname "$0")" && pwd)"
PACK="$(cd "$CASE/../../../../.." && pwd)"
WORK="$1"
SRC=/Users/gabs/Workspaces/c/studio-risine/lemind
COMMIT=3d603be80
RUN_SRC="$HOME/.claude/factory-runs/multica-st-67"

mkdir -p "$WORK/run/search"
git clone --quiet --no-checkout "$SRC" "$WORK/repo"
git -C "$WORK/repo" checkout --quiet --detach "$COMMIT"
mkdir -p "$WORK/repo/.claude/agents"
cp "$PACK/.claude/agents/code-search.md" "$WORK/repo/.claude/agents/"
echo ".claude/" >> "$(git -C "$WORK/repo" rev-parse --absolute-git-dir)/info/exclude"

cp "$RUN_SRC/issue.md" "$WORK/run/"
# The manifest points at the person's checkout; the agent must read the fixture instead.
sed "s#$SRC#$WORK/repo#g" "$RUN_SRC/manifest.md" > "$WORK/run/manifest.md"
