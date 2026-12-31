#!/usr/bin/env bash
# Proves the measures of the skill visual-consistency (scripts/measure.sh) on a local page with planted
# defects, and that the shapes of its references/fixes.md measure as aligned.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS="$REPO_DIR/plugins/tc96/skills"
PASSED=0; FAILED=0; SKIPPED=0
started=$(date +%s)

ok()   { printf 'ok       visual-consistency: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad()  { printf 'fail     visual-consistency: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -20 | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
skip() { printf 'skip     visual-consistency: %s\n' "$1"; SKIPPED=$((SKIPPED + 1)); }
report() {
  printf 'visual-consistency: %d passed, %d failed, %d skipped in %ds\n' "$PASSED" "$FAILED" "$SKIPPED" "$(( $(date +%s) - started ))"
  [ "$FAILED" -eq 0 ]
}
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "$2" ;; esac; }
lacks() { case "$2" in *"$3"*) bad "$1" "$2" ;; *) ok "$1" ;; esac; }

for need in node npm python3 curl; do
  command -v "$need" >/dev/null 2>&1 || { skip "$need not found, the measures are not proved"; report; exit $?; }
done
if ! command -v google-chrome >/dev/null 2>&1 && ! [ -d "/Applications/Google Chrome.app" ]; then
  skip "Google Chrome not found, the measures are not proved"; report; exit $?
fi

FIX="$(mktemp -d)"
SERVER=""
export TMPDIR="$FIX/tmp"
b() { bash "$SKILLS/browser-inspector/scripts/browser.sh" "$@" 2>&1; }
m() { bash "$SKILLS/visual-consistency/scripts/measure.sh" "$@" 2>&1; }
cleanup() {
  b stop >/dev/null 2>&1
  [ -n "$SERVER" ] && kill "$SERVER" 2>/dev/null
  rm -rf "$FIX"
}
trap cleanup EXIT
mkdir -p "$TMPDIR" "$FIX/app"

cat >"$FIX/app/index.html" <<'HTML'
<!doctype html><meta charset="utf-8"><title>Cards</title>
<style>
  * { box-sizing: border-box; margin: 0 }
  body { font: 16px/24px sans-serif; width: 900px }
  .grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 16px; margin-bottom: 24px }
  .bad { align-items: start }
  .bad article { padding: 16px }
  .bad article:last-child { padding: 13px }
  .good { grid-template-rows: auto 1fr auto; row-gap: 8px }
  .good article { display: grid; grid-row: span 3; grid-template-rows: subgrid; padding: 16px }
  .good h3 { grid-row: 1 } .good p { grid-row: 2 } .good footer { grid-row: 3 }
  li { display: flex; gap: 8px; width: 300px }
  .pinned span { flex: 1; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap }
  .pinned b { flex-shrink: 0 }
  .hidden { display: none }
  .center { width: 500px; margin-inline: auto }
</style>
<div class="grid bad">
  <article><h3>Short</h3><p>One line.</p><footer>Open</footer></article>
  <article><h3>A title that is long enough to need two or even three lines</h3><p>Two words.</p><footer>Open</footer></article>
  <article><h3>Short</h3><p>A body that is a good deal longer than the others and wraps.</p><footer>Open</footer></article>
</div>
<div class="grid good">
  <article><h3>Short</h3><p>One line.</p><footer>Open</footer></article>
  <article><h3>A title that is long enough to need two or even three lines</h3><footer>Open</footer></article>
  <article><h3>Short</h3><p>A body that is a good deal longer than the others and wraps.</p><footer>Open</footer></article>
</div>
<ul class="ragged"><li><span>Terms</span><b>→</b></li><li><span>Privacy and cookies</span><b>→</b></li><li class="hidden"><b>x</b></li></ul>
<ul class="pinned"><li><span>Terms</span><b>→</b></li><li><span>A name far too long to fit on a single line of this narrow list</span><b>→</b></li></ul>
<div class="center">Centered</div>
HTML
(cd "$FIX/app" && exec python3 -I -u -m http.server 0 --bind 127.0.0.1 >server.log 2>&1) &
SERVER=$!
port=""
for _ in $(seq 1 50); do
  port=$(sed -n 's/.* port \([0-9]*\) .*/\1/p' "$FIX/app/server.log" 2>/dev/null | head -1)
  [ -n "$port" ] && break
  sleep 0.1
done
[ -n "$port" ] || { bad "fixture: the server did not start" "$(cat "$FIX/app/server.log")"; report; exit 1; }

out=$(m items 2)
has "a missing selector prints the usage" "$out" "measure.sh items <page>"
out=$(b start)
has "the browser starts" "$out" "started: Chrome"
if [ "$FAILED" -gt 0 ]; then report; exit 1; fi
b new_page "http://127.0.0.1:$port/" >/dev/null

out=$(m items 2 '.bad > article')
has "cards of different heights are found" "$out" "heights "
has "parts on different lines are found" "$out" "<footer> starts at"
has "a card with another padding is found" "$out" "paddingTop: 16px (2), 13px (1)"
out=$(m items 2 '.good > article')
has "cards on shared rows are aligned, one without its body" "$out" "3 items: aligned"
lacks "aligned cards have no difference" "$out" "DIFFER"
out=$(m items 2 '.ragged > li')
has "a trailing icon with no shared edge is found" "$out" "<b> starts at"
has "a hidden item is not compared" "$out" "2 visible items"
out=$(m items 2 '.pinned > li')
lacks "a trailing icon after a long name is aligned" "$out" "DIFFER"
out=$(m values 2)
has "a spacing used by one element is counted and named" "$out" "13px (4)"
lacks "an automatic margin is not a value" "$out" "200px"
out=$(m items 2 '[class="center"]')
has "a selector with quotes works, one item compares with nothing" "$out" "nothing to compare"

report
