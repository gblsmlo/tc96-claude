#!/usr/bin/env bash
# Plans the E2E specs a change can affect, for a repository laid out by feature:
#   <features-root>/<feature>/**  is covered by  <spec-dir>/<feature>/**
# Anything the map does not know runs the whole suite (PW-CI-02): shared code,
# config, lockfile, workflow, or a feature with no spec folder.
#
# Usage: bash specs-afetadas.sh <base-ref> [features-root] [spec-dir]
#   defaults: apps/web/src/features  e2e
# Prints, for $GITHUB_OUTPUT or a shell `eval`:
#   mode=none|some|all
#   specs=<spec folders separated by spaces>   (only with mode=some)
#   reason=<the first path that forced mode=all>
# The caller runs `playwright test $specs` for some, `playwright test` for all,
# and nothing for none — never the runner with an empty filter.
set -euo pipefail

BASE="${1:?usage: specs-afetadas.sh <base-ref> [features-root] [spec-dir]}"
FEATURES="${2:-apps/web/src/features}"
SPECS="${3:-e2e}"
FEATURES="${FEATURES%/}"
SPECS="${SPECS%/}"

# Paths no spec can see. Extend per project; everything else counts.
inert() {
  case "$1" in
    *.md | docs/* | .claude/* | LICENSE | .gitignore) return 0 ;;
    *) return 1 ;;
  esac
}

mapfile -t changed < <(git diff --name-only "$BASE"...HEAD)

declare -A picked=()
for path in "${changed[@]}"; do
  [ -z "$path" ] && continue
  inert "$path" && continue

  # A spec folder named after a feature; any other folder (fixtures, pages,
  # helpers) is imported by specs of every feature.
  if [[ "$path" == "$SPECS"/*/* ]]; then
    rest="${path#"$SPECS"/}"
    if [ -d "$FEATURES/${rest%%/*}" ]; then
      picked["$SPECS/${rest%%/*}"]=1
      continue
    fi
  fi

  if [[ "$path" == "$FEATURES"/*/* ]]; then
    rest="${path#"$FEATURES"/}"
    feature="${rest%%/*}"
    if [ -d "$SPECS/$feature" ]; then
      picked["$SPECS/$feature"]=1
      continue
    fi
  fi

  # Shared code, a spec helper at the root of the spec dir, config, lockfile,
  # workflow, or a feature without specs: the map cannot narrow it.
  echo "mode=all"
  echo "reason=$path"
  exit 0
done

if [ "${#picked[@]}" -eq 0 ]; then
  echo "mode=none"
  echo "reason=no path a spec can see changed since $BASE"
  exit 0
fi

echo "mode=some"
echo "specs=$(printf '%s\n' "${!picked[@]}" | sort | tr '\n' ' ' | sed 's/ $//')"
echo "reason=${#picked[@]} feature(s) mapped"
