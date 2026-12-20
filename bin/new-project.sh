#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATES="$REPO_DIR/templates"
PLUGIN_DOCS="$REPO_DIR/plugins/tc96/docs"
CAPABILITY_INDEX="docs/capabilities/README.md"

TARGET="$PWD"
MONOREPO=0
CAPABILITIES=""
FORCE=0
DRY_RUN=0
INSTALLED=0
SKIPPED=0

usage() {
  cat <<EOF
Usage: bin/new-project.sh [--monorepo] [--capability=a,b] [--target <dir>] [--force] [--dry-run]

Copies the project templates into the current directory (or --target), then
the plugin docs listed in templates/base/knowledge.txt into its docs/.
Existing files are kept unless --force.

  (no flag)         single app: templates/base plus templates/single
  --monorepo        templates/base plus templates/monorepo (its AGENTS.md,
                    STRUCTURE.md and the capability catalog)
  --capability=a,b  docs/capabilities/<c>.md and docs/specs/<c>/ for each key, listed
                    in $CAPABILITY_INDEX; alone, it copies nothing else and
                    needs that catalog to exist
  --target <dir>    destination directory
  --force           replace files that already exist
  --dry-run         print what would happen and change nothing
EOF
}

fail() {
  echo "error: $1" >&2
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --monorepo) MONOREPO=1 ;;
    --capability=*)
      CAPABILITIES="${1#--capability=}"
      [ -n "${CAPABILITIES//,/}" ] || fail "--capability= needs at least one key"
      ;;
    --capability) fail "--capability= needs at least one key" ;;
    --target=*) TARGET="${1#--target=}" ;;
    --target) shift; [ $# -gt 0 ] || fail "--target needs a directory"; TARGET="$1" ;;
    --force) FORCE=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -h | --help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

PREFIX=""
[ "$DRY_RUN" -eq 1 ] && PREFIX="[dry-run] "

KEYS=""
if [ -n "$CAPABILITIES" ]; then
  KEYS="$(printf '%s' "$CAPABILITIES" | tr ',' ' ')"
  for key in $KEYS; do
    [[ "$key" =~ ^[a-z][a-z0-9-]*$ ]] ||
      fail "invalid capability key: $key (lowercase, digits and dashes, a business noun)"
  done
  if [ "$MONOREPO" -eq 0 ] && [ ! -f "$TARGET/$CAPABILITY_INDEX" ]; then
    fail "$TARGET/$CAPABILITY_INDEX not found: add --monorepo to create it"
  fi
fi

# $1: destination path; reads the file content from stdin.
write_file() {
  if [ -e "$1" ] && [ "$FORCE" -eq 0 ]; then
    cat >/dev/null
    echo "${PREFIX}skipped, already exists (use --force to replace): $1"
    SKIPPED=$((SKIPPED + 1))
    return
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    cat >/dev/null
  else
    mkdir -p "$(dirname "$1")"
    cat >"$1"
  fi
  echo "${PREFIX}installed: $1"
  INSTALLED=$((INSTALLED + 1))
}

copy_layer() {
  local rel
  while IFS= read -r rel; do
    write_file "$TARGET/$rel" <"$TEMPLATES/$1/$rel"
  done < <(cd "$TEMPLATES/$1" && find . -type f -not -name '.DS_Store' -not -name 'knowledge.txt' | sed 's|^\./||' | sort)
}

copy_knowledge() {
  local rel
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    [ -f "$PLUGIN_DOCS/$rel" ] || fail "knowledge.txt lists $rel, not found in $PLUGIN_DOCS"
    write_file "$TARGET/docs/$rel" <"$PLUGIN_DOCS/$rel"
  done <"$TEMPLATES/base/knowledge.txt"
}

copy_capability() {
  local rel
  while IFS= read -r rel; do
    write_file "$TARGET/${rel//__c__/$1}" < <(sed "s/{{c}}/$1/g" "$TEMPLATES/capability/$rel")
  done < <(cd "$TEMPLATES/capability" && find . -type f -not -name '.DS_Store' | sed 's|^\./||' | sort)
}

list_in_catalog() {
  local index="$TARGET/$CAPABILITY_INDEX"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "${PREFIX}would list $1 in $index"
    return
  fi
  if grep -Fq "]($1.md)" "$index"; then
    return
  fi
  if ! grep -q '^| Capability |' "$index"; then
    echo "no \"| Capability |\" table in $index: list $1 by hand"
    return
  fi
  awk -v row="| $1 | | \`packages/core/$1\` | | | | [$1.md]($1.md) |" '
    /^\| Capability \|/ { in_table = 1 }
    in_table && !/^\|/ { print row; in_table = 0; done = 1 }
    { print }
    END { if (in_table && !done) print row }
  ' "$index" >"$index.tmp"
  mv "$index.tmp" "$index"
  echo "listed $1 in $index"
}

echo "${PREFIX}target: $TARGET"
if [ -z "$KEYS" ] || [ "$MONOREPO" -eq 1 ]; then
  copy_layer base
  if [ "$MONOREPO" -eq 1 ]; then
    copy_layer monorepo
  else
    copy_layer single
  fi
  copy_knowledge
fi
for key in $KEYS; do
  copy_capability "$key"
  list_in_catalog "$key"
done
echo "${PREFIX}done: $INSTALLED installed, $SKIPPED skipped"
