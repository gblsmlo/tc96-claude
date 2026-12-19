#!/usr/bin/env bash
# PostToolUse hook (Edit|Write|MultiEdit): run the playwright-build self-check on the
# Playwright test file the tool just wrote, and hand every ✗ item back to Claude with its
# PW-* ID, so the fix happens while the file is open, not after delivery.
#
# Acts only on a Playwright test file:
#   - the name ends in .spec / .test / .e2e (.ts, .tsx, .js), or the file imports @playwright/test;
#   - and a playwright.config.* exists in one of its parent folders (so a bun test *.spec.ts
#     in a project without Playwright is left alone).
# Silent when every item passes, and never reports the same content twice.
# Declared in the frontmatter of playwright-build and playwright-diagnose.
# Debug: PLAYWRIGHT_CHECK_LOG=/path appends one line per run.
set -uo pipefail

log() { [ -n "${PLAYWRIGHT_CHECK_LOG:-}" ] && printf '%s\t%s\n' "$(date +%T)" "$*" >> "$PLAYWRIGHT_CHECK_LOG"; return 0; }

file=$(jq -r '.tool_input.file_path // .tool_response.filePath // empty' 2>/dev/null)
[ -n "$file" ] && [ -f "$file" ] || { log "skip: no file"; exit 0; }
case "$file" in */node_modules/*|*/.git/*) log "skip: vendored $file"; exit 0 ;; esac
case "$file" in *.ts|*.tsx|*.js|*.mjs) ;; *) log "skip: not code $file"; exit 0 ;; esac

name=$(basename "$file")
case "$name" in playwright.config.*) log "skip: config $file"; exit 0 ;; esac
if ! printf '%s' "$name" | grep -qE '\.(spec|test|e2e)\.(ts|tsx|js|mjs)$' && ! grep -q "@playwright/test" "$file"; then
  log "skip: not a Playwright test $file"; exit 0
fi

# A Playwright project above the file?
dir=$(cd "$(dirname "$file")" && pwd); config=""
while :; do
  for c in "$dir"/playwright.config.ts "$dir"/playwright.config.js "$dir"/playwright.config.mjs; do
    [ -f "$c" ] && { config=$c; break 2; }
  done
  [ "$dir" = / ] && break
  dir=$(dirname "$dir")
done
[ -n "$config" ] || { log "skip: no playwright.config above $file"; exit 0; }

# The self-check script, next to this hook in the pack.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
check="$here/../skills/playwright-build/scripts/autoverificar.sh"
[ -f "$check" ] || { log "skip: self-check script not found ($check)"; exit 0; }
command -v rg >/dev/null 2>&1 || { log "skip: rg not installed"; exit 0; }

# Same content as the last report for this file -> nothing new to say.
state="${TMPDIR:-/tmp}/claude-playwright-check"; mkdir -p "$state" 2>/dev/null
key=$(printf '%s' "$file" | sha256sum | cut -c1-32)
hash=$(sha256sum "$file" | cut -c1-64)
[ "$(cat "$state/$key" 2>/dev/null)" = "$hash" ] && { log "skip: unchanged $file"; exit 0; }
printf '%s' "$hash" > "$state/$key" 2>/dev/null

out=$(cd "$(dirname "$config")" && bash "$check" "$file" 2>&1 | sed 's/\x1b\[[0-9;]*m//g')
failed=$(printf '%s\n' "$out" | awk '/^ ?[0-9]+\. ✗/{p=1; print; next} /^ ?[0-9]+\. ✓/{p=0} /^$/{p=0} p && /^      /{print}')
log "ran: $(printf '%s\n' "$failed" | grep -c '✗') failing item(s) in $file"
[ -n "$failed" ] || exit 0

jq -n --arg f "$file" --arg d "$failed" '{
  decision: "block",
  reason: ("The playwright-build self-check flags " + $f + ". Fix each item, or justify the ones that stay in your Delivery block (cite the PW-* ID):\n" + $d)
}'
exit 0
