# shellcheck shell=bash disable=SC2034
# Sourced by install.sh and doctor.sh so both check the same targets; the
# variables are read there, which shellcheck cannot see from this file alone.

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
MACHINE="$(hostname -s)"
MARKETPLACE="tc96"
PLUGIN="tc96@$MARKETPLACE"
LINKED_ITEMS="CLAUDE.md AGENTS.md agents output-styles statusline.sh"
SETTINGS_BASE="$REPO_DIR/home/settings.json"
SETTINGS_OVERLAY="$REPO_DIR/machines/$MACHINE.settings.json"

report() {
  printf '%-8s %s\n' "$1" "$2"
}

merge_settings() {
  jq -s '.[0] * .[1]' "$SETTINGS_BASE" "$SETTINGS_OVERLAY"
}

marketplace_source() {
  claude plugin marketplace list --json 2>/dev/null |
    jq -r --arg name "$MARKETPLACE" '.[] | select(.name == $name) | .path // .repo // empty'
}

plugin_installed() {
  claude plugin list --json 2>/dev/null |
    jq -e --arg id "$PLUGIN" 'any(.[]; .id == $id)' >/dev/null
}
