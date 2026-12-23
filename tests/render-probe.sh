#!/usr/bin/env bash
# Proves the render probe of the skill react-perf-hunter (scripts/measure.sh, render-probe.js) on a small
# React page with planted defects: what rendered, why, what was avoidable, and listeners that only grow.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MEASURE="$REPO_DIR/plugins/tc96/skills/react-perf-hunter/scripts/measure.sh"
REACT=19.3.1
PASSED=0; FAILED=0; SKIPPED=0
started=$(date +%s)

ok()   { printf 'ok       probe: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad()  { printf 'fail     probe: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -20 | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
skip() { printf 'skip     probe: %s\n' "$1"; SKIPPED=$((SKIPPED + 1)); }
report() {
  printf 'probe: %d passed, %d failed, %d skipped in %ds\n' "$PASSED" "$FAILED" "$SKIPPED" "$(( $(date +%s) - started ))"
  [ "$FAILED" -eq 0 ]
}
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "$2" ;; esac; }

for need in bun node npm python3; do
  command -v "$need" >/dev/null 2>&1 || { skip "$need not found, the probe is not proved"; report; exit $?; }
done
if ! command -v google-chrome >/dev/null 2>&1 && ! [ -d "/Applications/Google Chrome.app" ]; then
  skip "Google Chrome not found, the probe is not proved"; report; exit $?
fi

FIX="$(mktemp -d)"
SERVER=""
export TMPDIR="$FIX/tmp"
m() { (cd "$FIX/app" && bash "$MEASURE" "$@" 2>&1); }
cleanup() {
  m stop-browser >/dev/null 2>&1
  [ -n "$SERVER" ] && kill "$SERVER" 2>/dev/null
  rm -rf "$FIX"
}
trap cleanup EXIT
mkdir -p "$TMPDIR" "$FIX/app"

printf '{ "name": "fixture", "private": true }\n' >"$FIX/app/package.json"
(cd "$FIX/app" && bun add --exact "react@$REACT" "react-dom@$REACT" >/dev/null 2>&1) ||
  { skip "react@$REACT could not be installed, the probe is not proved"; report; exit $?; }

cat >"$FIX/app/app.jsx" <<'JSX'
import { createContext, memo, useContext, useEffect, useState } from 'react'
import { createRoot } from 'react-dom/client'

const Theme = createContext(null)
const Steady = memo(function Steady() { return <i>steady</i> })
const Row = memo(function Row({ onPick }) { return <li onClick={onPick}>row</li> })
function Themed() { return <b>{useContext(Theme).color}</b> }
function Idle() { return <hr /> }
function Leaky() {
  useEffect(() => { window.addEventListener('resize', () => {}) }, [])
  return <em>leaky</em>
}
function App() {
  const [count, setCount] = useState(0)
  return (
    <Theme.Provider value={{ color: 'red' }}>
      <button onClick={() => setCount(count + 1)}>Add</button>
      <Steady /><Themed /><Idle /><Leaky key={count} />
      <ul>{Array.from({ length: 20 }, (_, id) => <Row key={id} onPick={() => setCount(0)} />)}</ul>
    </Theme.Provider>
  )
}
createRoot(document.getElementById('root')).render(<App />)
JSX
cat >"$FIX/app/server.js" <<'JS'
const build = async (mode) => {
  const { outputs } = await Bun.build({ entrypoints: ['app.jsx'], minify: mode === 'production', define: { 'process.env.NODE_ENV': JSON.stringify(mode) } })
  return outputs[0].text()
}
const scripts = { '/dev.js': await build('development'), '/prod.js': await build('production') }
const server = Bun.serve({
  hostname: '127.0.0.1',
  port: 0,
  fetch(request) {
    const { pathname } = new URL(request.url)
    if (scripts[pathname]) return new Response(scripts[pathname], { headers: { 'content-type': 'text/javascript' } })
    return new Response(`<!doctype html><title>Probe</title><div id="root"></div><script src="${pathname}.js"></script>`, { headers: { 'content-type': 'text/html' } })
  },
})
await Bun.write('port', String(server.port))
JS
(cd "$FIX/app" && exec bun server.js >server.log 2>&1) &
SERVER=$!
for _ in $(seq 1 50); do [ -s "$FIX/app/port" ] && break; sleep 0.1; done
[ -s "$FIX/app/port" ] || { bad "fixture: the server did not start" "$(cat "$FIX/app/server.log")"; report; exit 1; }
URL="http://127.0.0.1:$(cat "$FIX/app/port")"

out=$(m start-browser)
has "starts the browser" "$out" "started: Chrome"
if [ "$FAILED" -gt 0 ]; then report; exit 1; fi
page=$(m open "$URL/dev" | sed -n 's/^page: //p')

out=$(m load "$page" "$URL/dev")
has "a load counts first renders as mounts" "$out" "Row | 0 | 0 | 20 |"
has "a load is timed in a development build" "$out" "render time: "

add() { m click "$page" "$(m take_snapshot "$page" | sed -n 's/.*uid=\([0-9_]*\) button "Add".*/\1/p')" >/dev/null; }
m start "$page" >/dev/null
add; add
out=$(m stop "$page")
has "one commit per click" "$out" "commits: 2;"
has "the state that started the commits is named" "$out" "started by: App (state, 2x)"
has "a memo broken by a function prop is avoidable, with the prop" "$out" "Row | 40 | 40 | 0 |"
has "the reason names the prop and its new identity" "$out" "40x prop onPick (new identity, same content)"
has "a context value rebuilt in render is named" "$out" "2x context (new identity, same content)"
has "a child rendered by its parent alone is named" "$out" "2x parent rendered, nothing changed"
case "$out" in *"Steady |"*) bad "a memo that holds is not listed" "$out" ;; *) ok "a memo that holds is not listed" ;; esac
has "a listener left behind at each mount is counted" "$out" "listeners 2 -> 4"
case "$out" in *"error:"*) bad "the probe has no error" "$out" ;; *) ok "the probe has no error" ;; esac

out=$(m stop "$page")
has "stop with no recording says so" "$out" "not recording"

m reload "$page" "$URL/prod" >/dev/null
uid=$(m take_snapshot "$page" | sed -n 's/.*uid=\([0-9_]*\) button "Add".*/\1/p')
out=$(m record "$page" click "$uid")
has "record takes one action" "$out" "commits: 1;"
has "a production build is told apart" "$out" "production build"
has "a production build keeps the counts" "$out" "| 20 | 20 | 0 | - |"
out=$(m record "$page" wait 1)
has "a page left alone shows no commit" "$out" "commits: 0;"

report
