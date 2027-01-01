#!/usr/bin/env bash
# Proves how the widget of the skill web-audit reads changes of route, for the skill router-audit: a production
# build with TanStack Router, a slow guard, a slow loader, a split route, and an app with no router.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AUDIT="$REPO_DIR/plugins/tc96/skills/web-audit/scripts/audit.sh"
REACT=19.3.1
ROUTER=1.171.0
PASSED=0; FAILED=0; SKIPPED=0
started=$(date +%s)

ok()   { printf 'ok       router: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad()  { printf 'fail     router: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -40 | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
skip() { printf 'skip     router: %s\n' "$1"; SKIPPED=$((SKIPPED + 1)); }
report() {
  printf 'router: %d passed, %d failed, %d skipped in %ds\n' "$PASSED" "$FAILED" "$SKIPPED" "$(( $(date +%s) - started ))"
  [ "$FAILED" -eq 0 ]
}
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "$2" ;; esac; }
lacks() { case "$2" in *"$3"*) bad "$1" "$2" ;; *) ok "$1" ;; esac; }
# A number the text gives after a phrase, inside two limits.
within() { local n; n=$(printf '%s\n' "$2" | sed -n "s/.*$3 \([0-9][0-9]*\) ms.*/\1/p" | head -1); if [ -n "$n" ] && [ "$n" -ge "$4" ] && [ "$n" -le "$5" ]; then ok "$1"; else bad "$1 (${n:-nothing}, wanted $4 to $5)" "$2"; fi; }

for need in bun node npm python3; do
  command -v "$need" >/dev/null 2>&1 || { skip "$need not found, the routes are not proved"; report; exit $?; }
done
if ! command -v google-chrome >/dev/null 2>&1 && ! [ -d "/Applications/Google Chrome.app" ]; then
  skip "Google Chrome not found, the routes are not proved"; report; exit $?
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
printf '{ "name": "fixture", "private": true, "type": "module" }\n' >"$FIX/app/package.json"
if ! (cd "$FIX/app" && bun add --exact "react@$REACT" "react-dom@$REACT" "@tanstack/react-router@$ROUTER" >/dev/null 2>&1); then
  skip "the router could not be installed, the routes are not proved"; report; exit $?
fi

cat >"$FIX/app/reports.jsx" <<'JSX'
import { createLazyRoute } from '@tanstack/react-router'
export const Route = createLazyRoute('/reports')({
  component: () => <main><h1>Reports</h1><p style={{ fontSize: 40 }}>The monthly report is ready to read in this page, with every row below.</p></main>,
})
JSX
cat >"$FIX/app/main.jsx" <<'JSX'
import { useEffect } from 'react'
import { createRoot } from 'react-dom/client'
import { createRootRoute, createRoute, createRouter, Link, Outlet, RouterProvider } from '@tanstack/react-router'

const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms))
const get = (path) => fetch(path).then((answer) => answer.text())
const root = createRootRoute({ component: () => <><nav><Link to="/">Home</Link> <Link to="/orders" search={{ token: 'PLANTED' }}>Orders</Link> <Link to="/reports">Reports</Link> <Link to="/people" style={{ position: 'fixed', right: 60, bottom: 60 }}>People</Link></nav><Outlet /></> })
const page = (path, title, text, options = {}) => createRoute({ getParentRoute: () => root, path, component: () => <main><h1>{title}</h1><p style={{ fontSize: 40 }}>{text}</p></main>, ...options })
const Settings = () => {
  useEffect(() => { document.title = 'Settings' }, [])
  return <main><h1>Settings</h1></main>
}
const router = createRouter({
  defaultPreload: 'intent',
  routeTree: root.addChildren([
    page('/', 'Home', 'Welcome to the shop, pick a page above to start.'),
    page('/orders', 'Orders', 'Twelve orders are waiting to be packed and sent today.', { beforeLoad: () => wait(200), loader: async () => { await get('/api/a'); await get('/api/b') } }),
    page('/orders/$id', 'One order', 'This order is ready.'),
    page('/people', 'People', 'Everyone who works here.'),
    page('/settings', 'Settings', '', { component: Settings }),
    createRoute({ getParentRoute: () => root, path: '/reports' }).lazy(() => import('./reports.jsx').then((module) => module.Route)),
  ]),
})
createRoot(document.getElementById('root')).render(<RouterProvider router={router} />)
JSX
# No TanStack Router: a click draws a large side menu at once, and the content comes later or is smaller.
cat >"$FIX/app/other.html" <<'HTML'
<!doctype html><html lang="en"><title>Other</title>
<nav><a href="/slow">Slow</a> <a href="/quick">Quick</a></nav>
<aside><p id="menu">Menu</p></aside><div id="tree">Tree</div><main><h1>Start</h1></main>
<script>
const main = document.querySelector('main')
document.querySelector('nav').onclick = (event) => {
  event.preventDefault()
  const path = event.target.getAttribute('href')
  history.pushState(null, '', path)
  document.getElementById('menu').outerHTML = `<p id="menu" style="font-size: ${path === '/slow' ? 48 : 20}px">The menu of ${path} has these items to open</p>`
  document.getElementById('tree').innerHTML = `<p style="font-size: ${path === '/slow' ? 44 : 20}px">The tree of ${path} is a plain block with no role</p>`
  if (path === '/quick') { main.innerHTML = '<p style="font-size: 40px">The quick page shows its text at once, larger than the menu.</p>'; return }
  main.innerHTML = '<div class="animate-pulse" style="height: 40px; background: #ddd"></div>'
  setTimeout(() => { main.innerHTML = '<p>The list is here.</p>' }, 2500)
}
</script>
HTML
cat >"$FIX/app/server.js" <<'JS'
const server = Bun.serve({
  hostname: '127.0.0.1',
  port: 0,
  async fetch(request) {
    const { pathname } = new URL(request.url)
    if (pathname.startsWith('/api/')) {
      await Bun.sleep(200)
      return new Response('done')
    }
    const file = Bun.file(`dist${pathname}`)
    if (pathname === '/other') return new Response(Bun.file('other.html'))
    if (pathname === '/report') return new Response(Bun.file('dist/report.html'), { headers: { 'content-type': 'text/html' } })
    if (pathname.endsWith('.js') && (await file.exists())) return new Response(file)
    const script = pathname === '/plain' ? '' : '<script type="module" src="/main.js"></script>'
    return new Response(`<!doctype html><html lang="en"><title>Shop</title><div id="root"></div>${script}`, { headers: { 'content-type': 'text/html' } })
  },
})
await Bun.write('port', String(server.port))
JS
(cd "$FIX/app" && bun build main.jsx --outdir dist --splitting --minify --production --target browser >build.log 2>&1) ||
  { bad "fixture: the build failed" "$(cat "$FIX/app/build.log")"; report; exit 1; }
(cd "$FIX/app" && exec bun server.js >server.log 2>&1) &
SERVER=$!
for _ in $(seq 1 50); do [ -s "$FIX/app/port" ] && break; sleep 0.1; done
[ -s "$FIX/app/port" ] || { bad "fixture: the server did not start" "$(cat "$FIX/app/server.log")"; report; exit 1; }
URL="http://127.0.0.1:$(cat "$FIX/app/port")"

out=$(a start-browser --hidden)
has "starts the browser" "$out" "started: Chrome"
if [ "$FAILED" -gt 0 ]; then report; exit 1; fi
a open "$URL/" --react >/dev/null
sleep 1.5

out=$(a routes 1)
has "every route is listed, in a production build" "$out" "router: TanStack Router; 6 pages, 1 with their own code; preload intent"
has "a route with no link is listed" "$out" 'page   /orders/$id'
has "a route says what it has" "$out" "/orders (/orders) — guard, loader"

out=$(a go 1 /reports)
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
has "a route with a link is reached by a click" "$out" "by a click on its link"
has "the code of the route is counted" "$out" "code 1 files"
has "a title that stays is seen" "$out" "after: title same"

out=$(a go 1 /orders)
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
within "the time goes to the content, not to the first paint of the menu" "$out" "content" 550 1100
has "the content is named" "$out" " on div#root > main > p;"
has "the guard is timed" "$out" "step: /orders beforeLoad from"
has "the loader is timed" "$out" "step: /orders loader from 2"
has "requests that wait for each other are seen" "$out" "2 requests, 2 in a row"

out=$(a go 1 /settings)
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
has "a route with no link is reached by the router" "$out" "no link to it here"
has "with no click there is no time to content" "$out" "content not measured"
has "the router still says when it was done" "$out" "router done"
has "a new title is seen" "$out" "after: title new"

out=$(a go 1 /people)
has "a link under the widget is reached by a click" "$out" "content "
a go 1 / >/dev/null
uid=$(a take_snapshot 1 | sed -n 's/.*uid=\([0-9_]*\) link "People".*/\1/p' | head -1)
a click 1 "$uid" >/dev/null
has "a click reaches what is under the widget" "$(a evaluate_script '() => location.pathname' --pageId 1)" "/people"
sleep 3.2
uid=$(a take_snapshot 1 | sed -n 's/.*uid=\([0-9_]*\) button "Check again".*/\1/p' | head -1)
lacks "the widget can be clicked again after it stood aside" "$(a click 1 "$uid" 2>&1)" "rror"

a go 1 / >/dev/null
uid=$(a take_snapshot 1 | sed -n 's/.*uid=\([0-9_]*\) link "Orders".*/\1/p' | head -1)
a hover 1 "$uid" >/dev/null
sleep 1.2
out=$(a go 1 /orders)
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
has "work done before the click is told apart" "$out" "preloaded: "

out=$(a go 1 /orders)
has "a path that is already open changes nothing" "$out" "the address did not change"

out=$(a report 1 pass)
has "a guard that holds the data is found" "$out" "router/router-guard (TSR-LOAD-05)"
has "routes in the main script are found" "$out" "5 of 6 routes come in the main script"
has "a loader with no error screen is found" "$out" "router/router-error (TSR-LOAD-09)"
lacks "a search value is not in the report" "$out" "PLANTED"
out=$(printf '{"title":"T","language":"en","conditions":"c","pages":[{"name":"app","loads":["pass"],"use":["pass"]}],"findings":[{"title":"F","severity":"improve","area":"routes","where":"w","change":"c"}]}' | a result pass-audit)
has "the audit is saved" "$out" "saved: "
out=$(python3 -I -c 'import json, sys; rows = json.load(open(sys.argv[1]))["pages"][0]["routes"]; print(rows[0]["name"], rows[0]["visits"], rows[-1]["content"])' "$XDG_STATE_HOME/tc96/audits/pass-audit/result.json" 2>&1)
has "routes are put together, the slowest first" "$out" "/orders 2 None"
a page pass-audit >/dev/null

out=$(a repeat 1 "$URL/" /orders again)
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
has "a change is repeated three times" "$out" "3: "
lacks "a repeat begins with nothing loaded before" "$out" "preloaded: "
out=$(printf '{"title":"T","language":"en","conditions":"c","pages":[{"name":"app","loads":["pass"],"use":["pass"],"changes":["again-1","again-2","again-3"]}],"findings":[]}' | a result again-audit)
has "the three repeats are saved" "$out" "saved: "
out=$(python3 -I -c 'import json, sys; row = json.load(open(sys.argv[1]))["pages"][0]["routes"][0]; print(row["name"], row["visits"], len(row["preloaded"]))' "$XDG_STATE_HOME/tc96/audits/again-audit/result.json" 2>&1)
has "a repeated route ignores its visits with a cache" "$out" "/orders 3 0"

a evaluate_script '() => { const audit = window.__tc96Audit; const report = audit.report; window.__tc96Audit = { ...audit, report: (...given) => { const text = report(...given); const whole = JSON.parse(text); whole.limits.push("x".repeat(30000)); return JSON.stringify(whole) } }; return "ok" }' --pageId 1 >/dev/null
out=$(a report 1 long)
has "a report longer than the output limit is read whole" "$out" "saved: "
a evaluate_script '() => { delete window.__tc96Audit; return "ok" }' --pageId 1 >/dev/null
a load 1 "$URL/" --react >/dev/null

out=$(a evaluate_script '() => { window.__tc96Audit.remove(); const own = Object.getOwnPropertyDescriptor(window, "__TSR_ROUTER__"); return [own.writable === true, typeof own.value.navigate] }' --pageId 1 | tr -d '\n ')
has "removing the widget gives the router back" "$out" '[true,"function"]'

a load 1 "$URL/plain" >/dev/null
sleep 1.5
has "a page with no router says so" "$(a routes 1)" "router: none found"

a load 1 "$URL/other" >/dev/null
sleep 1.5
out=$(a go 1 /slow)
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
has "the menu is never the content, with another router" "$out" "content not measured"
wait_s=$(printf '%s\n' "$out" | sed -n 's/.*loading marks on the screen until \([0-9]\)\.[0-9]* s.*/\1/p')
if [ "$wait_s" = 2 ] || [ "$wait_s" = 3 ]; then ok "a skeleton is waited for and timed"; else bad "a skeleton is waited for and timed" "$out"; fi
out=$(a go 1 /quick)
[ -n "${SHOW:-}" ] && printf '%s\n' "$out"
has "the content is still measured with another router" "$out" " on main > p;"
lacks "a page with no skeleton has no loading time" "$out" "loading marks"
a report 1 other >/dev/null
out=$(printf '{"title":"T","language":"en","conditions":"c","pages":[{"name":"app","loads":["other"],"use":["other"]}],"findings":[]}' | a result other-audit)
has "an audit with a loading time is saved" "$out" "saved: "
out=$(python3 -I -c 'import json, sys; print(*[row["name"] for row in json.load(open(sys.argv[1]))["pages"][0]["routes"]])' "$XDG_STATE_HOME/tc96/audits/other-audit/result.json" 2>&1)
has "a route that kept loading comes before a quick one" "$out" "/slow /quick"
a page other-audit >/dev/null

cp "$XDG_STATE_HOME/tc96/audits/other-audit/index.html" "$FIX/app/dist/report.html"
a navigate_page 1 --url "$URL/report" >/dev/null
has "the page shows the loading time" "$(a take_snapshot 1)" "loading until"

cp "$XDG_STATE_HOME/tc96/audits/pass-audit/index.html" "$FIX/app/dist/report.html"
a navigate_page 1 --url "$URL/report" >/dev/null
out=$(a take_snapshot 1)
has "the page shows the changes of route" "$out" "Changes of route"
has "the page shows the steps of a route" "$out" "/orders guard 20"

report
