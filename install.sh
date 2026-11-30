#!/usr/bin/env bash
set -euo pipefail

PKG="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$PKG/.claude"
HOME_CLAUDE="$HOME/.claude"

usage() {
  cat <<'EOF'
Usage:
  ./install.sh global          link agents and hooks into ~/.claude
  ./install.sh project <dir>   copy .claude/ (without skills) into <dir> and merge its settings
  ./install.sh uninstall       remove what "global" linked and registered

Run the same command again after "git pull" to update.

Skills ship as the tc96 plugin, not through this script:
  claude plugin marketplace add <path or gblsmlo/tc96-claude>
  claude plugin install tc96@tc96-claude
EOF
}

die() { echo "error: $*" >&2; exit 1; }

require() {
  local t
  for t in "$@"; do command -v "$t" >/dev/null || die "$t is required"; done
}

warn_missing_tools() {
  local t missing=""
  for t in git jq python3 rg node bun; do
    command -v "$t" >/dev/null || missing="$missing $t"
  done
  [ -z "$missing" ] || echo "warning: not found:$missing (see Pré-requisitos in the README)"
}

replace_file() {
  cat "$2" > "$1"
  rm "$2"
}

merge_settings() {
  local target=$1 with_mcp=${2:-}
  local filter='def union(a; b): (a // []) + ((b // []) - (a // []));
    .[0] as $mine | .[1] as $pkg | $mine
    | .permissions.allow = union($mine.permissions.allow; $pkg.permissions.allow)
    | .permissions.deny  = union($mine.permissions.deny;  $pkg.permissions.deny)
    | .hooks = reduce (($pkg.hooks // {}) | to_entries[]) as $e
        (($mine.hooks // {}); .[$e.key] = union(.[$e.key]; $e.value))'
  if [ "$with_mcp" = with-mcp ]; then
    filter="$filter | .enabledMcpjsonServers = union(\$mine.enabledMcpjsonServers; \$pkg.enabledMcpjsonServers)"
  fi
  [ -f "$target" ] || echo '{}' > "$target"
  jq -s "$filter" "$target" "$SRC/settings.json" > "$target.new"
  replace_file "$target" "$target.new"
}

link() {
  local source=$1 dest=$2
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$source" ]; then return; fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    echo "skipped, already exists: $dest"
    return
  fi
  ln -s "$source" "$dest"
}

package_links() {
  local l
  for l in "$HOME_CLAUDE"/skills/* "$HOME_CLAUDE"/agents/* \
           "$HOME_CLAUDE/hooks" "$HOME_CLAUDE/docs" "$HOME_CLAUDE/referencias"; do
    [ -L "$l" ] || continue
    case "$(readlink "$l")" in "$SRC"/*) echo "$l" ;; esac
  done
}

mcp_server_names() {
  jq -r '.mcpServers | keys[]' "$PKG/.mcp.json"
}

install_global() {
  require jq
  mkdir -p "$HOME_CLAUDE/agents"

  local l a d name out
  while IFS= read -r l; do
    case "$l" in
      "$HOME_CLAUDE"/skills/*) rm "$l" ;;
      *) [ -e "$l" ] || rm "$l" ;;
    esac
  done < <(package_links)

  for a in "$SRC"/agents/*.md; do link "$a" "$HOME_CLAUDE/agents/$(basename "$a")"; done
  for d in hooks docs referencias; do link "$SRC/$d" "$HOME_CLAUDE/$d"; done

  if [ -f "$HOME_CLAUDE/settings.json" ] && [ ! -f "$HOME_CLAUDE/settings.json.bak" ]; then
    cp "$HOME_CLAUDE/settings.json" "$HOME_CLAUDE/settings.json.bak"
  fi
  merge_settings "$HOME_CLAUDE/settings.json"

  if command -v claude >/dev/null; then
    for name in $(mcp_server_names); do
      out=$(claude mcp add-json --scope user "$name" \
        "$(jq -c --arg n "$name" '.mcpServers[$n]' "$PKG/.mcp.json")" 2>&1) || echo "note: $out"
    done
  else
    echo "warning: claude CLI not found, MCP servers not registered"
  fi

  warn_missing_tools
  echo "done: linked into $HOME_CLAUDE"
  echo "skills: claude plugin marketplace add $PKG && claude plugin install tc96@tc96-claude"
}

install_project() {
  require git jq tar
  [ -n "${1:-}" ] || { usage; exit 1; }
  local dir
  dir=$(cd "$1" 2>/dev/null && pwd) || die "not a directory: $1"
  [ "$dir" != "$PKG" ] || die "the target is this package itself"

  mkdir -p "$dir/.claude"
  git -C "$PKG" archive --format=tar HEAD .claude | tar -x -C "$dir" \
    --exclude .claude/settings.json --exclude .claude/skills --exclude .claude/.claude-plugin

  merge_settings "$dir/.claude/settings.json" with-mcp

  local mcp="$dir/.mcp.json" entry
  [ -f "$mcp" ] || echo '{}' > "$mcp"
  jq -s '.[0].mcpServers = ((.[0].mcpServers // {}) + .[1].mcpServers) | .[0]' \
    "$mcp" "$PKG/.mcp.json" > "$mcp.new"
  replace_file "$mcp" "$mcp.new"

  for entry in .claude/worktrees/ .claude/settings.local.json; do
    grep -qxF "$entry" "$dir/.gitignore" 2>/dev/null || echo "$entry" >> "$dir/.gitignore"
  done

  warn_missing_tools
  echo "done: commit .claude/, .mcp.json and .gitignore in $dir"
  echo "skills: claude plugin marketplace add gblsmlo/tc96-claude && claude plugin install tc96@tc96-claude --scope project"
}

uninstall_global() {
  local l name
  while IFS= read -r l; do rm "$l"; done < <(package_links)
  if command -v claude >/dev/null; then
    for name in $(mcp_server_names); do
      claude mcp remove --scope user "$name" >/dev/null 2>&1 || true
    done
  fi
  echo "done: links removed; merged permissions and hooks stay in ~/.claude/settings.json (original in settings.json.bak)"
}

case "${1:-}" in
  global) install_global ;;
  project) install_project "${2:-}" ;;
  uninstall) uninstall_global ;;
  *) usage; exit 1 ;;
esac
