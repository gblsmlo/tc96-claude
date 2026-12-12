#!/usr/bin/env bash
# Creates the run folder of a delivery inside the target repository and keeps it out of git.
# Usage: bash run-folder.sh <board_id>        (from the target repository's root; ST-67, 135)
# Prints the run folder's path.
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

mkdir -p ".specs/$RUN_ID"

# factory-verifier can only edit, not create: the `## Verifier` heading must exist before stage 4.
VERIFICATION=".specs/$RUN_ID/verification.md"
if [ ! -f "$VERIFICATION" ]; then
  printf '# %s — verification\n\n## Search\n\n## Plan\n\n## Verifier\n' "$RUN_ID" > "$VERIFICATION"
fi

echo "$ROOT/.specs/$RUN_ID"
