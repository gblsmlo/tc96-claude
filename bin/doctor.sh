#!/usr/bin/env bash
set -uo pipefail

# shellcheck source=SCRIPTDIR/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

FAILED=0

fail() {
  report fail "$1"
  FAILED=1
}

check_link() {
  local src="$REPO_DIR/home/$1"
  local dest="$CLAUDE_DIR/$1"
  [ -e "$src" ] || return 0
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    report ok "$dest"
  elif [ -L "$dest" ]; then
    fail "$dest points to $(readlink "$dest"), expected $src"
  elif [ -e "$dest" ]; then
    fail "$dest is a regular file, expected a link to $src"
  else
    fail "$dest is missing"
  fi
}

check_settings() {
  local dest="$CLAUDE_DIR/settings.json"
  if [ ! -f "$SETTINGS_OVERLAY" ]; then
    check_link settings.json
    return
  fi
  if [ ! -f "$dest" ] || [ -L "$dest" ]; then
    fail "$dest should be a copy merged with $SETTINGS_OVERLAY"
  elif [ "$(merge_settings)" = "$(cat "$dest")" ]; then
    report ok "$dest (merged with $SETTINGS_OVERLAY)"
  else
    fail "$dest drifted from home/settings.json + $SETTINGS_OVERLAY; move the change into the repo, then run bin/install.sh"
  fi
}

check_plugin() {
  if ! command -v claude >/dev/null 2>&1; then
    fail "claude CLI not found"
    return
  fi
  local current_source
  current_source="$(marketplace_source)"
  if [ "$current_source" = "$REPO_DIR" ]; then
    report ok "marketplace $MARKETPLACE"
  elif [ -z "$current_source" ]; then
    fail "marketplace $MARKETPLACE is not added"
  else
    fail "marketplace $MARKETPLACE points to $current_source, expected $REPO_DIR"
  fi
  if plugin_installed; then
    report ok "plugin $PLUGIN"
  else
    fail "plugin $PLUGIN is not installed"
  fi
}

if ! command -v jq >/dev/null 2>&1; then
  fail "jq not found"
  exit 1
fi

echo "repo:    $REPO_DIR"
echo "target:  $CLAUDE_DIR"
echo "machine: $MACHINE"
echo

for item in $LINKED_ITEMS; do
  check_link "$item"
done
check_settings
check_plugin

echo
if [ "$FAILED" -eq 0 ]; then
  echo "all checks passed"
else
  echo "some checks failed"
fi
exit "$FAILED"
