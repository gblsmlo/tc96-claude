#!/usr/bin/env bash
# PostToolUse hook (Edit|Write|MultiEdit): format with `bun fmt` and apply safe lint fixes
# with `bun lint --fix` to ONLY the file the tool just wrote, then tell Claude about the
# diagnostics left in it.
#
# Bun variant of biome-format.sh, for the backend-builder agent. Safe to register more than
# once: a file already processed by a previous run is skipped silently.
#
# Rules:
#   - Bun without native `bun fmt` / `bun lint` -> do nothing. Never downloads, never upgrades.
#   - No format config above the file (.oxfmtrc.json, or [fmt] in bunfig.toml) -> no formatting.
#     The repo has not decided a style; formatting would rewrite the whole file.
#   - No lint config above the file (.oxlintrc.json, or [lint] in bunfig.toml) -> no linting.
#   - A linter that cannot start (config or plugin not loadable, dependencies not installed)
#     is a setup problem, not the file's: logged, never sent to Claude.
#   - `--no-script` on both: the hook runs the tool, not the repo's `lint` or `fmt` script.
#
# Debug: BUN_FORMAT_LOG=/path/to/log appends one line per run.
set -uo pipefail

log() { [ -n "${BUN_FORMAT_LOG:-}" ] && printf '%s\t%s\n' "$(date +%T)" "$*" >> "$BUN_FORMAT_LOG"; return 0; }

file=$(jq -r '.tool_input.file_path // .tool_response.filePath // empty' 2>/dev/null)
[ -n "$file" ] && [ -f "$file" ] || { log "skip: no file"; exit 0; }

case "$file" in
  */node_modules/*|*/.git/*|*/dist/*|*/build/*|*/.output/*) log "skip: vendored $file"; exit 0 ;;
esac
lintable=0
case "$file" in
  *.ts|*.tsx|*.mts|*.cts|*.js|*.jsx|*.mjs|*.cjs) lintable=1 ;;
  *.json|*.jsonc|*.css) ;;
  *) log "skip: unsupported $file"; exit 0 ;;
esac

command -v bun >/dev/null 2>&1 || { log "skip: no bun"; exit 0; }
bun fmt --help 2>&1 | grep -q '^Usage: bun fmt' || { log "skip: bun has no native fmt"; exit 0; }

# Walk up from the file to the directory that holds the config: a config file by name, or a
# bunfig.toml that has the section.
config_dir() {  # dir, section, names...
  local dir=$1 section=$2; shift 2
  while :; do
    for name in "$@"; do [ -e "$dir/$name" ] && { printf '%s\n' "$dir"; return 0; }; done
    [ -f "$dir/bunfig.toml" ] && grep -q "^\[$section\]" "$dir/bunfig.toml" && { printf '%s\n' "$dir"; return 0; }
    [ "$dir" = / ] && return 1
    dir=$(dirname "$dir")
  done
}
start=$(cd "$(dirname "$file")" && pwd)
fmt_dir=$(config_dir "$start" fmt .oxfmtrc.json .oxfmtrc.jsonc) || fmt_dir=""
lint_dir=""
[ "$lintable" = 1 ] && { lint_dir=$(config_dir "$start" lint .oxlintrc.json .oxlintrc.jsonc) || lint_dir=""; }
[ -n "$fmt_dir$lint_dir" ] || { log "skip: no fmt or lint config for $file"; exit 0; }

# One run per file at a time; skip if this exact content was already processed.
state="${TMPDIR:-/tmp}/claude-bun-format"; mkdir -p "$state"
key=$(printf '%s' "$file" | sha256sum | cut -c1-32)
if command -v flock >/dev/null; then exec 9>"$state/$key.lock"; flock -w 20 9 || exit 0; fi
hash() { sha256sum "$file" | cut -c1-64; }
if [ "$(cat "$state/$key.hash" 2>/dev/null)" = "$(hash)" ]; then log "skip: already processed $file"; exit 0; fi

if [ -n "$fmt_dir" ]; then
  (cd "$fmt_dir" && bun fmt --no-script "$file" >/dev/null 2>&1) || log "fmt failed: $file"
fi

out=""; status=0
if [ -n "$lint_dir" ]; then
  out=$(cd "$lint_dir" && bun lint --no-script --fix "$file" 2>&1); status=$?
  # The fixes may have moved code: format once more so the file ends formatted.
  [ -n "$fmt_dir" ] && (cd "$fmt_dir" && bun fmt --no-script "$file" >/dev/null 2>&1)
  if printf '%s\n' "$out" | grep -qE 'Cannot use the configuration file|Failed to load JS plugin|Cannot find module'; then
    log "skip lint: linter cannot start for $file"; status=0
  fi
fi
hash > "$state/$key.hash"
log "ran: status=$status $file"

[ "$status" -eq 0 ] && exit 0

# Diagnostics the linter could not fix safely: hand them to Claude next to the tool result.
summary=$(printf '%s\n' "$out" | grep -vE '^\s*$' | head -60)
jq -n --arg f "$file" --arg s "$summary" '{
  decision: "block",
  reason: ("bun fmt formatted \($f) and bun lint applied safe fixes, but these diagnostics remain in it. Fix them, or say why they should stay:\n\n" + $s)
}'
exit 0
