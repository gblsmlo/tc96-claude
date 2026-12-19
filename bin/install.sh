#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=SCRIPTDIR/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

BACKUP_DIR="$CLAUDE_DIR/backups/tc96-claude/$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0
SKIP_PLUGIN=0

usage() {
  cat <<EOF
Usage: bin/install.sh [--dry-run] [--skip-plugin]

Links home/ into $CLAUDE_DIR, writes settings.json (merged with
machines/$MACHINE.settings.json when it exists) and installs the
$PLUGIN plugin. Anything it replaces is moved to
$CLAUDE_DIR/backups/tc96-claude/<timestamp>/.

  --dry-run      Print what would change, change nothing
  --skip-plugin  Do not touch marketplaces or plugins
EOF
}

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --skip-plugin) SKIP_PLUGIN=1 ;;
    -h | --help) usage; exit 0 ;;
    *) echo "unknown option: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

run() {
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  would run: $*"
  else
    "$@"
  fi
}

backup() {
  run mkdir -p "$BACKUP_DIR"
  run mv "$1" "$BACKUP_DIR/"
  report backup "$1 -> $BACKUP_DIR/"
}

link_item() {
  local src="$REPO_DIR/home/$1"
  local dest="$CLAUDE_DIR/$1"
  [ -e "$src" ] || return 0
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    report ok "$dest"
    return 0
  fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    backup "$dest"
  fi
  run ln -s "$src" "$dest"
  report linked "$dest -> $src"
}

install_settings() {
  local dest="$CLAUDE_DIR/settings.json"

  if [ ! -f "$SETTINGS_OVERLAY" ]; then
    link_item settings.json
    return 0
  fi

  local merged
  merged="$(merge_settings)"
  if [ -f "$dest" ] && [ ! -L "$dest" ] && [ "$merged" = "$(cat "$dest")" ]; then
    report ok "$dest (merged with $SETTINGS_OVERLAY)"
    return 0
  fi
  # A link here points into home/; writing through it would overwrite the
  # shared base, so it is moved to the backup first.
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    backup "$dest"
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  would write: $dest"
  else
    printf '%s\n' "$merged" >"$dest"
  fi
  report wrote "$dest (merged with $SETTINGS_OVERLAY)"
}

install_plugin() {
  if [ "$SKIP_PLUGIN" -eq 1 ]; then
    report skip "plugin (--skip-plugin)"
    return 0
  fi
  if ! command -v claude >/dev/null 2>&1; then
    report skip "plugin: claude CLI not found"
    return 0
  fi

  local current_source
  current_source="$(marketplace_source)"
  if [ -z "$current_source" ]; then
    run claude plugin marketplace add "$REPO_DIR"
    report added "marketplace $MARKETPLACE -> $REPO_DIR"
  elif [ "$current_source" = "$REPO_DIR" ]; then
    report ok "marketplace $MARKETPLACE"
  else
    # Replacing another source switches every plugin from that marketplace on
    # this machine, so the person removes the old one on purpose.
    echo "error: marketplace $MARKETPLACE already points to $current_source" >&2
    echo "       run: claude plugin marketplace remove $MARKETPLACE" >&2
    echo "       then run bin/install.sh again" >&2
    return 1
  fi

  if plugin_installed; then
    report ok "plugin $PLUGIN"
  else
    run claude plugin install "$PLUGIN"
    report added "plugin $PLUGIN"
  fi
}

command -v jq >/dev/null 2>&1 || { echo "error: jq is required" >&2; exit 1; }

if [ "$DRY_RUN" -eq 1 ]; then
  echo "dry run: nothing will change"
fi
echo "repo:    $REPO_DIR"
echo "target:  $CLAUDE_DIR"
echo "machine: $MACHINE"
echo

run mkdir -p "$CLAUDE_DIR"
for item in $LINKED_ITEMS; do
  link_item "$item"
done
install_settings
install_plugin
