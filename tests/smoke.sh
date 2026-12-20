#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONSUMERS="$REPO_DIR/tests/consumers"
NEW_PROJECT="$REPO_DIR/bin/new-project.sh"
PLUGIN_DIR="$REPO_DIR/plugins/tc96"

CHECK_PLUGIN=0
UPDATE=0
FAILED=0

usage() {
  cat <<EOF
Usage: tests/smoke.sh [--plugin] [--update]

Installs each consumer project (single app, monorepo) into a temporary
directory with bin/new-project.sh and compares it, file by file and line by
line, with the committed tree in tests/consumers/<name>/.

  --plugin  also start claude -p in each consumer with --plugin-dir
            plugins/tc96 and fail if the plugin does not load (needs a
            logged-in claude CLI)
  --update  replace tests/consumers/<name>/ with a fresh install
EOF
}

for arg in "$@"; do
  case "$arg" in
    --plugin) CHECK_PLUGIN=1 ;;
    --update) UPDATE=1 ;;
    -h | --help) usage; exit 0 ;;
    *) echo "unknown option: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

report() {
  printf '%-8s %s\n' "$1" "$2"
}

# Reading only the first event stops claude before it reaches the model.
check_plugin() {
  local init
  init="$(cd "$1" && claude -p "Reply with OK" --plugin-dir "$PLUGIN_DIR" \
    --setting-sources project,local --output-format stream-json --verbose \
    --max-turns 1 </dev/null 2>&1 | head -1)" || true
  if printf '%s' "$init" | jq -e --arg path "$PLUGIN_DIR" '
    .type == "system" and .subtype == "init"
    and any(.plugins[]?; .path == $path)
    and ((.plugin_errors // []) | length == 0)
    and ((.mcp_server_errors // []) | length == 0)
  ' >/dev/null 2>&1; then
    report ok "$2: plugin loaded"
  else
    report fail "$2: plugin did not load cleanly"
    printf '%s' "$init" | jq -c --arg path "$PLUGIN_DIR" \
      '{plugin_loaded: any(.plugins[]?; .path == $path), plugin_errors, mcp_server_errors}' 2>/dev/null ||
      printf '%s\n' "${init:-<no output from claude>}" | head -c 2000
    FAILED=1
  fi
}

# $1: installed project; $2: its name.
check_projection() {
  local rel bad=0
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    if ! cmp -s "$PLUGIN_DIR/docs/$rel" "$1/docs/$rel"; then
      report fail "$2: docs/$rel differs from plugins/tc96/docs/$rel"
      bad=1
      FAILED=1
    fi
  done <"$REPO_DIR/templates/base/knowledge.txt"
  [ "$bad" -eq 0 ] && report ok "$2: knowledge.txt files match plugins/tc96/docs/"
  return 0
}

# $1: consumer name; the rest: bin/new-project.sh options.
check_consumer() {
  local name="$1" dir="$WORK/$1" expected="$CONSUMERS/$1"
  shift
  mkdir -p "$dir"
  "$NEW_PROJECT" --target "$dir" "$@" >/dev/null
  check_projection "$dir" "$name"
  if [ "$UPDATE" -eq 1 ]; then
    rm -rf "$expected"
    mkdir -p "$CONSUMERS"
    cp -R "$dir" "$expected"
    report updated "${expected#"$REPO_DIR"/}/"
  elif [ ! -d "$expected" ]; then
    report fail "$name: missing ${expected#"$REPO_DIR"/}/ (run with --update)"
    FAILED=1
  elif diff -ru "$expected" "$dir" >"$WORK/$name.diff"; then
    report ok "$name: matches ${expected#"$REPO_DIR"/}/"
  else
    report fail "$name: differs from ${expected#"$REPO_DIR"/}/ (run with --update if the change is intended)"
    sed "s|$WORK/$name|<installed>|g" "$WORK/$name.diff"
    FAILED=1
  fi
  if [ "$CHECK_PLUGIN" -eq 1 ]; then
    check_plugin "$dir" "$name"
  fi
}

check_consumer single
check_consumer monorepo --monorepo --capability=billing

exit "$FAILED"
