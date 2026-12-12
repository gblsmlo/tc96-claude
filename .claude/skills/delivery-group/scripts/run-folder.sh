#!/usr/bin/env bash
# Creates the run folder of a delivery inside the target repository and keeps it out of git.
# Creates facts/ and sprints/, and copies thresholds.default to thresholds when absent.
# Usage: bash run-folder.sh <board_id>        (from the target repository's root; ST-67, 135)
# Prints the run folder's path.
# Exit: 0 created or already there, 2 invalid board id or not run from the repository root.
set -euo pipefail

RUN_ID="${1:?usage: run-folder.sh <board_id>}"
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
for pattern in ".claude/worktrees/" ".specs/"; do
  grep -qxF "$pattern" "$EXCLUDE" || echo "$pattern" >> "$EXCLUDE"
done

RUN=".specs/$RUN_ID"
mkdir -p "$RUN/facts" "$RUN/sprints"
[ -f "$RUN/thresholds" ] || cp "$(dirname "$0")/thresholds.default" "$RUN/thresholds"
echo "$ROOT/$RUN"
