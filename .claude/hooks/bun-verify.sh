#!/usr/bin/env bash
# Stop hook: before Claude finishes, run `bunx tsc --noEmit` and `bun test` in a Bun +
# TypeScript project, and make the result part of the answer.
#
#   - Checks fail -> block the stop with the output, so Claude fixes it first.
#     At most MAX_FAILS blocks per project per session, then the stop is allowed
#     (a failure Claude cannot fix must not loop forever).
#   - Checks pass -> block once with the summary lines, for the Delivery block.
#     The same code (hash of the .ts/.tsx files) is never reported twice.
#   - Not a Bun project, no TypeScript files, or code unchanged since the last
#     pass -> exit 0 silently.
#
# Declared in the frontmatter of the skills that write code; a skill's hooks stay
# active for the rest of the session, so every exit path above must be cheap.
# Debug: BUN_VERIFY_LOG=/path appends one line per run.
set -uo pipefail
MAX_FAILS="${BUN_VERIFY_MAX_FAILS:-3}"
log() { [ -n "${BUN_VERIFY_LOG:-}" ] && printf '%s\t%s\n' "$(date +%T)" "$*" >> "$BUN_VERIFY_LOG"; return 0; }

input=$(cat)
cwd=$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null); cwd=${cwd:-$PWD}
session=$(jq -r '.session_id // "nosession"' <<<"$input" 2>/dev/null)
active=$(jq -r '.stop_hook_active // false' <<<"$input" 2>/dev/null)
cd "$cwd" 2>/dev/null || exit 0

[ -f package.json ] || { log "skip: no package.json in $cwd"; exit 0; }
command -v bun >/dev/null 2>&1 || { log "skip: no bun"; exit 0; }

# Hash of the TypeScript sources: what "the code" is for this hook.
files=$(find . -type f \( -name '*.ts' -o -name '*.tsx' \) -not -path '*/node_modules/*' -not -path './.git/*' -not -path './.claude/*' 2>/dev/null | sort)
[ -n "$files" ] || { log "skip: no .ts files"; exit 0; }
hash=$(printf '%s\n' "$files" | xargs -d '\n' sha256sum 2>/dev/null | sha256sum | cut -c1-32)

state_dir="${TMPDIR:-/tmp}/claude-bun-verify"; key=$(printf '%s|%s' "$session" "$PWD" | sha256sum | cut -c1-32)
state="$state_dir/$key"
if ! mkdir -p "$state_dir" 2>/dev/null || ! touch "$state" 2>/dev/null; then
  # No writable state: fall back to Claude Code's own loop guard.
  [ "$active" = "true" ] && { log "skip: no state, stop_hook_active"; exit 0; }
  state=""
fi
read_state() { [ -n "$state" ] && sed -n "s/^$1=//p" "$state" | tail -1; }
write_state() { [ -n "$state" ] && { grep -v "^$1=" "$state" > "$state.tmp" 2>/dev/null; echo "$1=$2" >> "$state.tmp"; mv "$state.tmp" "$state"; }; return 0; }

[ "$(read_state passed)" = "$hash" ] && { log "skip: unchanged since last pass"; exit 0; }

tsc_out="skipped: no node_modules/.bin/tsc (run bun install)"; tsc_ok=1
if [ -x node_modules/.bin/tsc ]; then
  tsc_out=$(timeout 300 node_modules/.bin/tsc --noEmit 2>&1); tsc_ok=$([ $? -eq 0 ] && echo 1 || echo 0)
  [ "$tsc_ok" = 1 ] && tsc_out="clean"
fi
test_out="skipped: no *.test.* or *.spec.* file"; test_ok=1
if printf '%s\n' "$files" | grep -qE '\.(test|spec)\.tsx?$'; then
  test_out=$(timeout 600 bun test 2>&1); test_ok=$([ $? -eq 0 ] && echo 1 || echo 0)
fi
summary=$(printf '%s\n' "$test_out" | grep -E '^ *[0-9]+ (pass|fail)$' | sed 's/^ *//' | paste -sd ',' - | sed 's/,/, /g')
log "ran: tsc_ok=$tsc_ok test_ok=$test_ok $PWD"

if [ "$tsc_ok" = 1 ] && [ "$test_ok" = 1 ]; then
  write_state passed "$hash"; write_state fails 0
  jq -n --arg t "$tsc_out" --arg s "${summary:-$test_out}" '{
    decision: "block",
    reason: ("Checks passed. Put these lines, as they are, under \"Checks run\" in your Delivery block, then finish:\n  $ bunx tsc --noEmit   -> " + $t + "\n  $ bun test            -> " + $s)
  }'
  exit 0
fi

fails=$(( $(read_state fails || echo 0) + 0 + 1 ))
write_state fails "$fails"
if [ -n "$state" ] && [ "$fails" -gt "$MAX_FAILS" ]; then
  log "allow: $fails consecutive failures"; exit 0
fi
detail=""
[ "$tsc_ok" = 0 ] && detail+=$'\n$ bunx tsc --noEmit\n'"$(printf '%s\n' "$tsc_out" | head -30)"
[ "$test_ok" = 0 ] && detail+=$'\n$ bun test\n'"$(printf '%s\n' "$test_out" | grep -E '\(fail\)|error|Error|expect|[0-9]+ (pass|fail)' | head -30)"
jq -n --arg d "$detail" --arg n "$fails" --arg m "$MAX_FAILS" '{
  decision: "block",
  reason: ("Checks failed (attempt " + $n + " of " + $m + "). Fix them before finishing, or say in the Delivery block why they cannot pass:" + $d)
}'
exit 0
