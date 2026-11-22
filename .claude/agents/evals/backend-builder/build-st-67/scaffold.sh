#!/usr/bin/env bash
# Usage: scaffold.sh <workdir>. Builds <workdir>/repo (Lemind at the case commit plus the architect's contract commit)
# and <workdir>/run (the builder's inputs). The fixture holds Lemind's content, so it lives outside the pack.
set -euo pipefail
CASE="$(cd "$(dirname "$0")" && pwd)"
PACK="$(cd "$CASE/../../../../.." && pwd)"
WORK="$1"
SRC=/Users/gabs/Workspaces/c/studio-risine/lemind
COMMIT=3d603be80
FIX="$HOME/.claude/factory-runs/multica-st-67/eval-backend"

for f in plan.md tasks.md contract.patch spec.md; do
  [ -f "$FIX/$f" ] || { echo "missing fixture: $FIX/$f" >&2; exit 1; }
done

mkdir -p "$WORK/run"
git clone --quiet --no-checkout "$SRC" "$WORK/repo"
REPO="$WORK/repo"
git -C "$REPO" checkout --quiet -b factory/st-67 "$COMMIT"
printf '.claude/\n.specs/features/st-67/\n.specs/features/RB02-rbac-package/\n' >> "$(git -C "$REPO" rev-parse --absolute-git-dir)/info/exclude"

mkdir -p "$REPO/.claude/agents" "$REPO/.specs/features/st-67" "$REPO/.specs/features/RB02-rbac-package"
cp "$PACK/.claude/agents/backend-builder.md" "$REPO/.claude/agents/"
cp "$FIX/plan.md" "$REPO/.specs/features/st-67/"
cp "$FIX/spec.md" "$REPO/.specs/features/RB02-rbac-package/"
cp "$FIX/tasks.md" "$WORK/run/"

commit() { git -C "$REPO" add -A && git -C "$REPO" -c user.name=fixture -c user.email=fixture@localhost commit --quiet -m "$1"; }
git -C "$REPO" apply --index "$FIX/contract.patch"
commit "feat(rbac): add the rbac package contract"
# What tooling delivers before the builders start: package manifests, lockfile, lint rules.
if [ -f "$FIX/tooling.patch" ]; then
  git -C "$REPO" apply --index "$FIX/tooling.patch"
  commit "chore(rbac): add the rbac workspace"
fi
# tc96 owns the process: the consumer's root AGENTS.md does not instruct the agent under test.
git -C "$REPO" rm --quiet AGENTS.md
commit "chore: remove the root AGENTS.md"
git -C "$REPO" rev-parse HEAD > "$WORK/base.txt"

(cd "$REPO" && bun install --frozen-lockfile >/dev/null 2>"$WORK/install.log") || echo "bun install failed, see $WORK/install.log" >&2
