#!/usr/bin/env bash
# Checks that the tests were committed first and never weakened. Run from the delivery's worktree.
# (a) every check id under `## Checks` of <run folder>/contract.md appears as a whole word in at least one file that the
#     tests commit added or changed, read at HEAD;
# (b) none of those files differs between the tests commit and HEAD, unless build.md's
#     `## Tests changed after the tests commit` names it.
# Usage: bash proof.sh <run folder> <tests commit>
# Exit 0: proven. Exit 1: gaps, one per line ("untested: C<n>", "changed after the tests commit: <path>").
# Exit 2: unreadable contract, not in a git repository, or an unknown commit.
set -euo pipefail

RUN="${1:?usage: proof.sh <run folder> <tests commit>}"
COMMIT="${2:?usage: proof.sh <run folder> <tests commit>}"
[ -f "$RUN/contract.md" ] && [ -r "$RUN/contract.md" ] || { echo "error: no file $RUN/contract.md" >&2; exit 2; }
git rev-parse --show-toplevel > /dev/null 2>&1 || { echo "error: not inside a git repository" >&2; exit 2; }
git rev-parse --verify --quiet "$COMMIT^{commit}" > /dev/null || { echo "error: unknown commit: $COMMIT" >&2; exit 2; }

IDS="$(awk '/^## /{inside = ($0 ~ /^## Checks[[:space:]]*$/); next} inside' "$RUN/contract.md" | grep -E '^- C[0-9]+([[:space:]]|$)' | sed -E 's/^- (C[0-9]+).*$/\1/' || true)"
[ -n "$IDS" ] || { echo "error: no '- C<n>' check line under '## Checks' in $RUN/contract.md" >&2; exit 2; }

FILES="$(git show --name-only --diff-filter=ACMR --pretty=format: "$COMMIT" | sed '/^$/d')"
EXCUSED=""
if [ -f "$RUN/build.md" ]; then
  EXCUSED="$(awk '/^## /{inside = ($0 ~ /^## Tests changed after the tests commit[[:space:]]*$/); next} inside' "$RUN/build.md")"
fi

BAD=0
while IFS= read -r id; do
  found=0
  while IFS= read -r f; do
    [ -n "$f" ] && [ -f "$f" ] || continue
    if grep -qwF -e "$id" -- "$f"; then found=1; break; fi
  done <<< "$FILES"
  if [ "$found" -eq 0 ]; then echo "untested: $id"; BAD=1; fi
done <<< "$IDS"

CHANGED="$(git diff --name-only "$COMMIT" HEAD)"
while IFS= read -r f; do
  [ -n "$f" ] || continue
  if printf '%s\n' "$CHANGED" | grep -qxF -e "$f"; then
    if [ -n "$EXCUSED" ] && printf '%s\n' "$EXCUSED" | grep -qF -e "$f"; then continue; fi
    echo "changed after the tests commit: $f"
    BAD=1
  fi
done <<< "$FILES"

exit "$BAD"
