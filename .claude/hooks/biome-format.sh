#!/usr/bin/env bash
# PostToolUse hook (Edit|Write|MultiEdit): format and apply safe lint fixes with Biome
# to ONLY the file the tool just wrote, then tell Claude about diagnostics left in it.
#
# Biome variant. Shared by the frontend-builder and frontend-ui-builder agents and the frontend writer skills;
# a project on another toolchain (e.g. Vite+) wires its own sibling script instead.
# Safe to register more than once: a file already formatted by a previous run is
# skipped silently.
#
# Rules:
#   - No Biome config (biome.json/biome.jsonc) above the file -> do nothing.
#     The repo has not decided a style; formatting would rewrite the whole file.
#   - No local Biome binary (node_modules/.bin/biome) -> do nothing. Never downloads.
#   - Config and binary are searched upward from the edited file, so worktrees and
#     monorepo packages use their own.
#
# Debug: BIOME_HOOK_LOG=/path/to/log appends one line per run.
set -uo pipefail

log() { [ -n "${BIOME_HOOK_LOG:-}" ] && printf '%s\t%s\n' "$(date +%T)" "$*" >> "$BIOME_HOOK_LOG"; return 0; }

file=$(jq -r '.tool_input.file_path // .tool_response.filePath // empty' 2>/dev/null)
[ -n "$file" ] && [ -f "$file" ] || { log "skip: no file"; exit 0; }

case "$file" in
  */node_modules/*|*/.git/*|*/dist/*|*/build/*|*/.output/*) log "skip: vendored $file"; exit 0 ;;
esac
case "$file" in
  *.ts|*.tsx|*.mts|*.cts|*.js|*.jsx|*.mjs|*.cjs|*.json|*.jsonc|*.css|*.graphql|*.gql) ;;
  *) log "skip: unsupported $file"; exit 0 ;;
esac

# Walk up from the file to find the Biome config and the local binary.
find_up() {  # dir, names...
  local dir=$1; shift
  while :; do
    for name in "$@"; do [ -e "$dir/$name" ] && { printf '%s\n' "$dir/$name"; return 0; }; done
    [ "$dir" = / ] && return 1
    dir=$(dirname "$dir")
  done
}
start=$(cd "$(dirname "$file")" && pwd)
config=$(find_up "$start" biome.json biome.jsonc) || { log "skip: no biome config for $file"; exit 0; }
biome=$(find_up "$start" node_modules/.bin/biome) || { log "skip: no local biome for $file"; exit 0; }

# One run per file at a time; skip if this exact content was already processed.
state="${TMPDIR:-/tmp}/claude-biome-hook"; mkdir -p "$state"
key=$(printf '%s' "$file" | sha256sum | cut -c1-32)
if command -v flock >/dev/null; then exec 9>"$state/$key.lock"; flock -w 20 9 || exit 0; fi
hash() { sha256sum "$file" | cut -c1-64; }
if [ "$(cat "$state/$key.hash" 2>/dev/null)" = "$(hash)" ]; then log "skip: already processed $file"; exit 0; fi

out=$(cd "$(dirname "$config")" && "$biome" check --write --no-errors-on-unmatched \
        --colors=off --max-diagnostics=20 "$file" 2>&1)
status=$?
hash > "$state/$key.hash"
log "ran: status=$status $file"

[ "$status" -eq 0 ] && exit 0

# Diagnostics Biome could not fix safely: hand them to Claude next to the tool result.
summary=$(printf '%s\n' "$out" | grep -vE '^\s*$' | head -60)
jq -n --arg f "$file" --arg s "$summary" '{
  decision: "block",
  reason: ("Biome formatted \($f) and applied safe fixes, but these diagnostics remain in it. Fix them, or say why they should stay:\n\n" + $s)
}'
exit 0
