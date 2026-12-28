#!/usr/bin/env bash
# Proves the widget, the script and the report page of the skill web-audit (its scripts folder) on pages with
# planted defects: what is measured, what is found, what is saved, and that the widget does not measure itself.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AUDIT="$REPO_DIR/plugins/tc96/skills/web-audit/scripts/audit.sh"
REACT=19.3.1
PASSED=0; FAILED=0; SKIPPED=0
started=$(date +%s)

ok()   { printf 'ok       widget: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad()  { printf 'fail     widget: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -40 | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
skip() { printf 'skip     widget: %s\n' "$1"; SKIPPED=$((SKIPPED + 1)); }
report() {
  printf 'widget: %d passed, %d failed, %d skipped in %ds\n' "$PASSED" "$FAILED" "$SKIPPED" "$(( $(date +%s) - started ))"
  [ "$FAILED" -eq 0 ]
}
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "$2" ;; esac; }
lacks() { case "$2" in *"$3"*) bad "$1" "$2" ;; *) ok "$1" ;; esac; }

for need in bun node npm python3; do
  command -v "$need" >/dev/null 2>&1 || { skip "$need not found, the widget is not proved"; report; exit $?; }
done
if ! command -v google-chrome >/dev/null 2>&1 && ! [ -d "/Applications/Google Chrome.app" ]; then
  skip "Google Chrome not found, the widget is not proved"; report; exit $?
fi

FIX="$(mktemp -d)"
SERVER=""
export TMPDIR="$FIX/tmp" XDG_STATE_HOME="$FIX/state"
a() { (cd "$FIX/app" && bash "$AUDIT" "$@" 2>&1); }
cleanup() {
  a stop-browser >/dev/null 2>&1
  [ -n "$SERVER" ] && kill "$SERVER" 2>/dev/null
  rm -rf "$FIX"
}
trap cleanup EXIT
mkdir -p "$TMPDIR" "$FIX/app"
printf '{ "name": "fixture", "private": true }\n' >"$FIX/app/package.json"
HAS_REACT=1
(cd "$FIX/app" && bun add --exact "react@$REACT" "react-dom@$REACT" >/dev/null 2>&1) || HAS_REACT=""

cat >"$FIX/app/app.jsx" <<'JSX'
import { useState } from 'react'
import { createRoot } from 'react-dom/client'

function ProductCard({ onPick }) {
  return <div onClick={onPick}>Pick</div>
}
function App() {
  const [path, setPath] = useState(location.pathname)
  const go = () => { history.pushState(null, '', '/react/orders?token=PLANTED'); setPath(location.pathname) }
  return <main><h1>Shop {path}</h1><button onClick={go}>Orders</button><ProductCard onPick={go} /></main>
}
createRoot(document.getElementById('root')).render(<App />)
JSX
cat >"$FIX/app/bad.js" <<'JS'
const block = (ms) => { const end = performance.now() + ms; while (performance.now() < end); }
document.querySelector('#slow').addEventListener('click', function slowHandler() { block(300) })
setTimeout(() => { document.querySelector('#late').style.height = '200px' }, 700)
setTimeout(() => block(250), 1000)
JS
cat >"$FIX/app/server.js" <<'JS'
const page = (body, head = '') => `<!doctype html><html${head.includes('title') ? ' lang="en"' : ''}><head>${head}</head><body style="margin:0;background:#fff;color:#000">${body}</body></html>`
const BAD = page(`<div id="late" style="height:0"></div>
  <img loading="lazy" src="/hero.svg" style="width:800px;height:400px;display:block">
  <h1>Title</h1><h3>Skipped</h3>
  <p style="color:#aaa">Pale text</p>
  <input id="field" placeholder="Name"><button id="slow">Slow</button>
  <button id="nameless"><svg width="20" height="20"></svg></button>
  <a href="/x" tabindex="3">Third</a>
  <div style="width:3000px">wide</div><script src="/bad.js"></script>`, '<meta name="viewport" content="width=device-width, user-scalable=no">')
const GOOD = page(`<main><h1>Fine</h1><p>Plain text that is long enough to be the largest thing here, and stays.</p><button style="padding:12px">Go</button>
  <a href="/x"><picture style="display:contents"><img alt="Home" src="data:image/gif;base64,R0lGODlhAQABAAAAACw=" width="40" height="40"></picture></a>
  <a href="#main" style="position:absolute;left:-9999px;color:transparent">Skip</a>
  <ul>${'<li>row</li>'.repeat(700)}</ul></main>`, '<title>Fine</title>')
const script = async (entry) => {
  const { outputs } = await Bun.build({ entrypoints: [entry], define: { 'process.env.NODE_ENV': '"development"' } })
  return outputs[0].text()
}
const files = { '/bad.js': await Bun.file('bad.js').text(), '/app.js': process.argv[2] ? await script('app.jsx') : '' }
const html = (body) => new Response(body, { headers: { 'content-type': 'text/html', 'content-security-policy': "default-src 'self'; style-src 'self'; style-src-attr 'unsafe-inline'; require-trusted-types-for 'script'" } })
const server = Bun.serve({
  hostname: '127.0.0.1',
  port: 0,
  async fetch(request) {
    const { pathname } = new URL(request.url)
    if (pathname === '/bad') return html(BAD)
    if (pathname === '/good') return html(GOOD)
    if (pathname === '/report') return new Response(Bun.file('report.html'), { headers: { 'content-type': 'text/html' } })
    if (pathname.startsWith('/react')) return html(page('<div id="root"></div><script src="/app.js"></script>', '<title>Shop</title>'))
    if (pathname === '/hero.svg') {
      await Bun.sleep(400)
      return new Response('<svg xmlns="http://www.w3.org/2000/svg" width="800" height="400"><rect width="800" height="400" fill="#264"/><circle cx="200" cy="200" r="90" fill="#fa3"/></svg>' + `<!--${'x'.repeat(40000)}-->`, { headers: { 'content-type': 'image/svg+xml' } })
    }
    return files[pathname] ? new Response(files[pathname], { headers: { 'content-type': 'text/javascript' } }) : new Response('no', { status: 404 })
  },
})
await Bun.write('port', String(server.port))
JS
(cd "$FIX/app" && exec bun server.js "$HAS_REACT" >server.log 2>&1) &
SERVER=$!
for _ in $(seq 1 50); do [ -s "$FIX/app/port" ] && break; sleep 0.1; done
[ -s "$FIX/app/port" ] || { bad "fixture: the server did not start" "$(cat "$FIX/app/server.log")"; report; exit 1; }
URL="http://127.0.0.1:$(cat "$FIX/app/port")"
uid_of() { a take_snapshot 1 | sed -n "s/.*uid=\([0-9_]*\) $1.*/\1/p" | head -1; }

out=$(a start-browser --hidden)
has "starts the browser" "$out" "started: Chrome"
if [ "$FAILED" -gt 0 ]; then report; exit 1; fi

out=$(a open "$URL/bad?token=PLANTED")
has "open prints the page" "$out" "page: 1"
sleep 2
a click 1 "$(uid_of 'button "Slow"')" >/dev/null
sleep 1
out=$(a report 1 bad-before)
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
has "the LCP element is the image, with its file" "$out" "file /hero.svg"
has "the slow part of the LCP is shown" "$out" "LCP parts: TTFB"
has "the interaction is on the button" "$out" " on button#slow at /bad"
case "$out" in *"INP "[34][0-9][0-9]" ms (improve)"*) ok "the interaction takes its 300 ms" ;; *) bad "the interaction takes its 300 ms" "$out" ;; esac
lacks "the shift is counted" "$out" "CLS 0.000"
has "the script that blocks is named" "$out" "/bad.js"
has "blocking time counts only what passes 50 ms" "$out" "Blocking 2"
for check in performance/lcp-lazy accessibility/page-lang accessibility/page-title accessibility/page-main \
  accessibility/heading-skip accessibility/zoom-blocked accessibility/side-scroll accessibility/img-alt \
  accessibility/control-name accessibility/field-label accessibility/tab-order accessibility/contrast; do
  has "finds $check" "$out" "$check "
done
lacks "a query value is not in the report" "$out" "PLANTED"

snapshot=$(a take_snapshot 1)
has "the panel is drawn on a page with a strict policy" "$snapshot" "Audit indicators"
console=$(a list_console_messages 1)
lacks "the panel breaks no policy of the page" "$console" "Content Security Policy"

a load 1 "$URL/good" --baseline bad-before >/dev/null
sleep 3
a click 1 "$(uid_of 'button "Check again"')" >/dev/null
a click 1 "$(uid_of 'button "Move to the next corner"')" >/dev/null
sleep 1
out=$(a report 1 good-after)
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
has "a click on the panel is not an interaction of the page" "$out" "INP not measured"
lacks "the panel's own work is not in the scripts" "$out" "script: "
lacks "the widget knows it came before the page" "$out" "came after the load"
has "the panel makes no layout shift" "$out" "CLS 0.000 (good)"
has "the panel is not the LCP" "$out" "LCP element: main > p"
lacks "a sound page has nothing to fix" "$out" "fail: "
has "the panel shows the value from before" "$(a take_snapshot 1)" "was "
out=$(a compare bad-before good-after)
has "compare warns about different pages" "$out" "warning: not the same page"
has "compare counts what was fixed" "$out" "| accessibility/img-alt | 1 | 0 |"

a navigate_page 1 --url "$URL/good" >/dev/null
out=$(a report 1)
has "a page with no widget says so" "$out" "no widget on this page"
a widget 1 >/dev/null
sleep 1
out=$(a report 1)
has "the widget enters a loaded page and reads its paint" "$out" "LCP element: main > p"
has "a widget that came late says so" "$out" "came after the load"
has "steps are shown" "$(a step 1 "It's \"quoted\"")" "shown"

out=$(a read pasted <"$XDG_STATE_HOME/tc96/audits/bad-before.json")
has "a report copied from the panel is read and saved" "$out" "saved: $XDG_STATE_HOME/tc96/audits/pasted.json"

audit() {
  printf '{"title":"T </script><img src=x onerror=PLANTED_RUN()>","language":"pt-BR","conditions":"c","pages":[{"name":"/bad","loads":["bad-before","good-after"],"use":["bad-before"]}],"findings":[{"title":"Later","severity":"improve","area":"react","where":"w","change":"c"},{"title":"First","severity":"%s","area":"accessibility","where":"w","change":"c"}]}' "$1"
}
out=$(audit wrong | a result shop)
has "an audit with a wrong field is refused, with the field" "$out" "finding 2: severity is one of"
out=$(audit stops | a result shop)
has "an audit is saved as result.json" "$out" "audits/shop/result.json"
out=$(python3 -I -c 'import json, sys; r = json.load(open(sys.argv[1])); m = r["pages"][0]["metrics"]; print(r["findings"][0]["title"], len(m["lcp"]["values"]), len(m["inp"]["values"]), m["lcp"]["min"] <= m["lcp"]["value"] <= m["lcp"]["max"])' "$XDG_STATE_HOME/tc96/audits/shop/result.json" 2>&1)
has "findings are ordered, and the middle value comes from the reports" "$out" "First 2 1 True"
has "saved audits are listed" "$(a results)" "shop — "
out=$(a page shop)
has "the page is written beside its data" "$out" "audits/shop/index.html"
cp "$XDG_STATE_HOME/tc96/audits/shop/index.html" "$FIX/app/report.html"
a navigate_page 1 --url "$URL/report" >/dev/null
out=$(a take_snapshot 1)
has "the page shows the audit in its language" "$out" "O que corrigir primeiro"
has "text of the audit stays text" "$out" "T </script><img src=x"
lacks "the page has no error" "$(a list_console_messages 1)" "[error]"

if [ -n "$HAS_REACT" ]; then
  a load 1 "$URL/react" --react >/dev/null
  sleep 1
  a click 1 "$(uid_of 'button "Orders"')" >/dev/null
  sleep 1.5
  out=$(a report 1)
  [ -n "${SHOW:-}" ] && printf '%s\n' "$out"
  has "React is read, with its build" "$out" "react: $REACT, development build"
  has "an interaction belongs to the route where it began" "$out" "at /react;"
has "commits are counted by route" "$out" "route: /react/orders"
  has "a finding names its component" "$out" "in <ProductCard>"
  has "a click with no keyboard way is found" "$out" "accessibility/click-no-key"
  lacks "a route is kept with no query" "$out" "PLANTED"
  out=$(a evaluate_script '() => window.__reactProbe.start()' --pageId 1)
  has "the render probe works beside the widget" "$out" "recording"
else
  skip "react@$REACT could not be installed, the React part is not proved"
fi

out=$(a a11y 1)
has "Lighthouse runs on the page" "$out" "ccessibility"
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
lacks "Lighthouse does not read the panel" "$out" "tc96-audit"

report
