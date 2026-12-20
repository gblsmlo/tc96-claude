#!/usr/bin/env bash
# PostToolUse hook (Edit|Write|MultiEdit), the file layer of the edit point: on ONLY the file
# the tool just wrote, format with `bun fmt`, apply safe lint fixes with `bun lint --fix`, type
# check it with `bun check --no-follow-imports`, then tell Claude what is left in it.
# Rules: TOOL-02 (same command as the project's scripts, on fewer files), TOOL-10 (silent when
# it passes), TOOL-12 (the file layer of type checking).
#
# Wired in the plugin's hooks.json. Safe to register more than once: a file already processed
# by a previous run is skipped silently.
#
#   - Bun without native `bun fmt` / `bun lint` -> no formatting or linting. Never downloads,
#     never upgrades.
#   - No format config above the file (.oxfmtrc.json, or [fmt] in bunfig.toml) -> no formatting.
#     The repo has not decided a style; formatting would rewrite the whole file.
#   - No lint config above the file (.oxlintrc.json, or [lint] in bunfig.toml) -> no linting.
#   - Type check only for .ts/.tsx/.mts/.cts with a tsconfig.json above it, and only when the
#     nearest `typecheck` script is `bun check`: a project on tsc has no way to check one file
#     with its tsconfig, and a different checker would break TOOL-02.
#   - A linter or checker that cannot start (config or plugin not loadable, dependencies not
#     installed) is a setup problem, not the file's: logged, never sent to Claude.
#   - `--no-script` everywhere: the hook runs the tool, not the repo's script of the same name.
#   - An edited code or config file (JS/TS, JSON, TOML, bun.lock) leaves a mark for this
#     session, which bun-verify.sh (the scope layer) needs before it runs. The mark keeps the
#     commit each repository was on at its first edit, so commits made during the session
#     stay in the scope of a repository with no origin/HEAD.
#
# Wired in hooks.json with a 120 s timeout; the per-command limits below (20+20+20+45 s, 10 s
# for the file lock) fit inside it, and apply only where `timeout`/`gtimeout` and `flock` exist.
# Debug: BUN_FORMAT_LOG=/path/to/log appends one line per run.
set -uo pipefail

log() { [ -n "${BUN_FORMAT_LOG:-}" ] && printf '%s\t%s\n' "$(date +%T)" "$*" >> "$BUN_FORMAT_LOG"; return 0; }
# macOS has no `timeout` unless coreutils is installed: without one, run with no limit.
if command -v timeout >/dev/null 2>&1; then to() { timeout "$@"; }
elif command -v gtimeout >/dev/null 2>&1; then to() { gtimeout "$@"; }
else to() { shift; "$@"; }; fi
if command -v sha256sum >/dev/null 2>&1; then SHA=(sha256sum); else SHA=(shasum -a 256); fi
sha() { "${SHA[@]}" "$@"; }

input=$(cat)
file=$(jq -r '.tool_input.file_path // .tool_response.filePath // empty' <<<"$input" 2>/dev/null)
session=$(jq -r '.session_id // "nosession"' <<<"$input" 2>/dev/null)
[ -n "$file" ] && [ -f "$file" ] || { log "skip: no file"; exit 0; }

case "$file" in
  */node_modules/*|*/.git/*|*/dist/*|*/build/*|*/.output/*) log "skip: vendored $file"; exit 0 ;;
esac
case "$file" in
  *.ts|*.tsx|*.mts|*.cts|*.js|*.jsx|*.mjs|*.cjs|*.json|*.jsonc|*.toml|*/bun.lock)
    verify_dir="${TMPDIR:-/tmp}/claude-bun-verify"
    mark="$verify_dir/edited-$(printf '%s' "$session" | sha | cut -c1-32)"
    if mkdir -p "$verify_dir" 2>/dev/null && touch "$mark" 2>/dev/null; then
      top=$(git -C "$(dirname "$file")" rev-parse --show-toplevel 2>/dev/null)
      head=$(git -C "$(dirname "$file")" rev-parse HEAD 2>/dev/null)
      if [ -n "$top" ] && [ -n "$head" ] && ! awk -F '\t' -v t="$top" '$1 == t { f = 1 } END { exit !f }' "$mark"; then
        printf '%s\t%s\n' "$top" "$head" >> "$mark"
      fi
    fi ;;
esac
lintable=0; typeable=0
case "$file" in
  *.ts|*.tsx|*.mts|*.cts) lintable=1; typeable=1 ;;
  *.js|*.jsx|*.mjs|*.cjs) lintable=1 ;;
  *.json|*.jsonc|*.css) ;;
  *) log "skip: unsupported $file"; exit 0 ;;
esac

command -v bun >/dev/null 2>&1 || { log "skip: no bun"; exit 0; }

# Walk up from the file to the directory that holds the config: a config file by name, or a
# bunfig.toml that has the section.
config_dir() {  # dir, section, names...
  local dir=$1 section=$2; shift 2
  while :; do
    for name in "$@"; do [ -e "$dir/$name" ] && { printf '%s\n' "$dir"; return 0; }; done
    [ -n "$section" ] && [ -f "$dir/bunfig.toml" ] && grep -q "^\[$section\]" "$dir/bunfig.toml" && { printf '%s\n' "$dir"; return 0; }
    [ "$dir" = / ] && return 1
    dir=$(dirname "$dir")
  done
}
# The nearest package.json above the file that declares a typecheck script, and that script.
typecheck_script() {  # dir
  local dir=$1 script
  while :; do
    if [ -f "$dir/package.json" ]; then
      script=$(jq -r '.scripts.typecheck // empty' "$dir/package.json" 2>/dev/null)
      [ -n "$script" ] && { printf '%s\n' "$script"; return 0; }
    fi
    [ "$dir" = / ] && return 1
    dir=$(dirname "$dir")
  done
}

start=$(cd "$(dirname "$file")" && pwd)
fmt_dir=""; lint_dir=""; ts_dir=""
if grep -q '^Usage: bun fmt' <<<"$(bun fmt --help 2>&1)"; then
  fmt_dir=$(config_dir "$start" fmt .oxfmtrc.json .oxfmtrc.jsonc) || fmt_dir=""
  [ "$lintable" = 1 ] && { lint_dir=$(config_dir "$start" lint .oxlintrc.json .oxlintrc.jsonc) || lint_dir=""; }
else
  log "no fmt/lint: bun has no native fmt"
fi
if [ "$typeable" = 1 ] && grep -q '^Usage: bun check' <<<"$(bun check --help 2>&1)"; then
  case "$(typecheck_script "$start")" in
    "bun check"*) ts_dir=$(config_dir "$start" "" tsconfig.json) || ts_dir="" ;;
    *) log "no typecheck: nearest typecheck script is not bun check" ;;
  esac
fi
[ -n "$fmt_dir$lint_dir$ts_dir" ] || { log "skip: no fmt, lint or typecheck for $file"; exit 0; }

# One run per file at a time; skip if this exact content was already processed.
state="${TMPDIR:-/tmp}/claude-bun-format"; mkdir -p "$state"
key=$(printf '%s' "$file" | sha | cut -c1-32)
if command -v flock >/dev/null; then exec 9>"$state/$key.lock"; flock -w 10 9 || exit 0; fi
hash() { sha "$file" | cut -c1-64; }
if [ "$(cat "$state/$key.hash" 2>/dev/null)" = "$(hash)" ]; then log "skip: already processed $file"; exit 0; fi

if [ -n "$fmt_dir" ]; then
  (cd "$fmt_dir" && to 20 bun fmt --no-script "$file" >/dev/null 2>&1) || log "fmt failed: $file"
fi

lint_out=""; lint_status=0
if [ -n "$lint_dir" ]; then
  lint_out=$(cd "$lint_dir" && to 20 bun lint --no-script --fix "$file" 2>&1); lint_status=$?
  # The fixes may have moved code: format once more so the file ends formatted.
  [ -n "$fmt_dir" ] && (cd "$fmt_dir" && to 20 bun fmt --no-script "$file" >/dev/null 2>&1)
  if grep -qE 'Cannot use the configuration file|Failed to load JS plugin|Cannot find module' <<<"$lint_out"; then
    log "skip lint: linter cannot start for $file"; lint_status=0
  fi
fi

# After the fixes, so the line numbers match the file Claude reads next.
type_errors=""
if [ -n "$ts_dir" ]; then
  type_out=$(cd "$ts_dir" && to 45 bun check --no-script --no-pretty --no-follow-imports "$file" 2>&1)
  type_status=$?
  type_errors=$(printf '%s\n' "$type_out" | grep -E 'error TS[0-9]+' | head -30)
  if [ "$type_status" -ne 0 ] && [ -z "$type_errors" ]; then
    log "skip typecheck: checker cannot start for $file"
  fi
fi
hash > "$state/$key.hash"
log "ran: lint_status=$lint_status type_errors=$([ -n "$type_errors" ] && echo yes || echo no) $file"

[ "$lint_status" -eq 0 ] && [ -z "$type_errors" ] && exit 0

detail=""; rules=""
if [ "$lint_status" -ne 0 ]; then
  detail+=$'\n$ bun lint --no-script --fix '"$file"$'\n'"$(printf '%s\n' "$lint_out" | grep -vE '^\s*$' | head -60)"$'\n'
  rules="TOOL-04"
fi
if [ -n "$type_errors" ]; then
  detail+=$'\n$ bun check --no-script --no-follow-imports '"$file"$'\n'"$type_errors"$'\n'
  rules="${rules:+$rules, }TOOL-12"
fi
jq -n --arg f "$file" --arg r "$rules" --arg d "$detail" '{
  decision: "block",
  reason: ("Blocked: \($f) still has diagnostics after the edit hook formatted and fixed it. Rule \($r) (docs/foundations/tooling.md). Fix: correct them in \($f); a lint rule is silenced only with a reason on the same line.\n" + $d)
}'
exit 0
