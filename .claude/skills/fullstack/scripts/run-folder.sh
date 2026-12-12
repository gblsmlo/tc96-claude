#!/usr/bin/env bash
# Creates the run folder of a fullstack run inside the target repository and keeps it out of git.
# Usage: bash run-folder.sh <slug>        (from the repository root; habit-tracker)
# Prints the run folder's path.
set -euo pipefail

SLUG="${1:?usage: run-folder.sh <slug>}"
case "$SLUG" in
  */* | .* | *..* | *[!a-z0-9-]*) echo "error: the slug is kebab case: $SLUG" >&2; exit 2 ;;
esac

ROOT="$(git rev-parse --show-toplevel)"
if [ "$ROOT" != "$(pwd -P)" ]; then
  echo "error: run from the repository root ($ROOT), not $(pwd -P)" >&2
  exit 2
fi

# info/exclude, not .gitignore: the run must not leave a diff in the person's checkout.
EXCLUDE="$(git rev-parse --git-path info/exclude)"
mkdir -p "$(dirname "$EXCLUDE")"
touch "$EXCLUDE"
grep -qxF ".specs/" "$EXCLUDE" || echo ".specs/" >> "$EXCLUDE"

RUN=".specs/fullstack-$SLUG"
mkdir -p "$RUN/sprints"
[ -f "$RUN/thresholds" ] || cp "$(dirname "$0")/thresholds.default" "$RUN/thresholds"
[ -f "$RUN/calibration.md" ] || printf '# Calibration\n\nThe person'"'"'s disagreements with past verdicts. The Evaluator reads them as examples.\n' > "$RUN/calibration.md"
echo "$ROOT/$RUN"
