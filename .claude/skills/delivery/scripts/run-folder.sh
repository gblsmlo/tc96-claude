#!/usr/bin/env bash
# Creates the run folder of a delivery inside the target repository and keeps it out of git.
# Usage: bash run-folder.sh <board>-<key>        (from the target repository's root)
# Prints the run folder's path.
set -euo pipefail

RUN_ID="${1:?usage: run-folder.sh <board>-<key>}"
case "$RUN_ID" in
  */* | .* | *..*) echo "error: invalid run id: $RUN_ID" >&2; exit 2 ;;
esac

ROOT="$(git rev-parse --show-toplevel)"
if [ "$ROOT" != "$(pwd -P)" ]; then
  echo "error: run from the repository root ($ROOT), not $(pwd -P)" >&2
  exit 2
fi

# info/exclude, not .gitignore: the delivery must not leave a diff in the person's checkout.
EXCLUDE="$(git rev-parse --git-path info/exclude)"
mkdir -p "$(dirname "$EXCLUDE")"
touch "$EXCLUDE"
for pattern in ".claude/delivery-runs/" ".claude/worktrees/" ".specs/"; do
  grep -qxF "$pattern" "$EXCLUDE" || echo "$pattern" >> "$EXCLUDE"
done

mkdir -p ".claude/delivery-runs/$RUN_ID"
echo "$ROOT/.claude/delivery-runs/$RUN_ID"
