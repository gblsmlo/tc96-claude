#!/usr/bin/env bash
# Proves the wrapper of the skill browser-inspector (scripts/browser.sh) on a local page with planted
# secrets: the source line of an error, masking, the address limit, files kept in the captures folder,
# one browser at a time, and nothing left running.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BROWSER="$REPO_DIR/plugins/tc96/skills/browser-inspector/scripts/browser.sh"
PASSED=0; FAILED=0; SKIPPED=0
started=$(date +%s)

ok()   { printf 'ok       browser: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad()  { printf 'fail     browser: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -20 | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
skip() { printf 'skip     browser: %s\n' "$1"; SKIPPED=$((SKIPPED + 1)); }
report() {
  printf 'browser: %d passed, %d failed, %d skipped in %ds\n' "$PASSED" "$FAILED" "$SKIPPED" "$(( $(date +%s) - started ))"
  [ "$FAILED" -eq 0 ]
}
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "$2" ;; esac; }
lacks() { case "$2" in *"$3"*) bad "$1" "$2" ;; *) ok "$1" ;; esac; }

for need in bun node npm python3 curl; do
  command -v "$need" >/dev/null 2>&1 || { skip "$need not found, the wrapper is not proved"; report; exit $?; }
done
if ! command -v google-chrome >/dev/null 2>&1 && ! [ -d "/Applications/Google Chrome.app" ]; then
  skip "Google Chrome not found, the wrapper is not proved"; report; exit $?
fi

FIX="$(mktemp -d)"
SERVER=""
export TMPDIR="$FIX/tmp"
b() { (cd "$FIX/app" && bash "$BROWSER" "$@" 2>&1); }
cleanup() {
  b stop >/dev/null 2>&1
  [ -n "$SERVER" ] && kill "$SERVER" 2>/dev/null
  rm -rf "$FIX"
}
trap cleanup EXIT
mkdir -p "$TMPDIR" "$FIX/app"

cat >"$FIX/app/app.ts" <<'TS'
type Order = { id: number; customer?: { name: string } }
function customerName(order: Order): string {
  return order.customer!.name.toUpperCase()
}
document.querySelector('#load')!.addEventListener('click', async () => {
  const headers = { authorization: 'Bearer PLANTED-header' }
  const response = await fetch('/api/orders?token=PLANTED-query&page=2', { headers })
  console.log('token=PLANTED-console')
  document.querySelector('#out')!.textContent = ((await response.json()) as Order[]).map(customerName).join()
})
TS
cat >"$FIX/app/server.ts" <<'TS'
await Bun.build({ entrypoints: ['app.ts'], sourcemap: 'linked', minify: true, outdir: 'dist' })
const page = '<!doctype html><title>Orders</title><button id="load">Load</button><p id="out"></p><script src="/app.js"></script>'
const server = Bun.serve({
  hostname: '127.0.0.1',
  port: 0,
  fetch(request) {
    const { pathname } = new URL(request.url)
    if (pathname === '/') return new Response(page, { headers: { 'content-type': 'text/html', 'set-cookie': 'sid=PLANTED-cookie' } })
    if (pathname === '/api/orders') return Response.json([{ id: 1, accessToken: process.env.PLANTED_BODY, code: 'E_KEPT' }])
    if (pathname === '/leave') return Response.redirect('https://example.com/', 302)
    return new Response(Bun.file(`dist${pathname}`))
  },
})
await Bun.write('port', String(server.port))
TS
(cd "$FIX/app" && PLANTED_BODY="PLANTED-$RANDOM" exec bun server.ts >server.log 2>&1) &
SERVER=$!
for _ in $(seq 1 50); do [ -s "$FIX/app/port" ] && break; sleep 0.1; done
[ -s "$FIX/app/port" ] || { bad "fixture: the server did not start" "$(cat "$FIX/app/server.log")"; report; exit 1; }
URL="http://127.0.0.1:$(cat "$FIX/app/port")"

out=$(b up https://example.com)
has "an address outside the machine is refused, with the rule" "$out" "Rule BROWSE-01"
out=$(b up http://localhost@example.com/)
has "a local name before @ does not pass for a local address" "$out" "Rule BROWSE-01"
out=$(b list_pages)
has "a tool before start is refused" "$out" "no browser is running"

out=$(b start)
has "starts" "$out" "started: Chrome"
if [ "$FAILED" -gt 0 ]; then report; exit 1; fi
out=$(b start)
has "a second browser is refused" "$out" "Rule BROWSE-07"

b new_page "$URL/" >/dev/null
uid=$(b take_snapshot 2 | sed -n 's/.*uid=\([0-9_]*\) button "Load".*/\1/p')
all="$(b set_logpoints 2 "app.ts:3 'order', order.id, order.customer")"
all="$all$(b click 2 "$uid")"
sleep 0.5
console=$(b list_console_messages 2)
has "a logpoint prints a value of the source line" "$console" "order 1 undefined"
error=$(printf '%s\n' "$console" | sed -n 's/^msgid=\([0-9]*\) .*TypeError.*/\1/p' | head -1)
out=$(b get_console_message 2 "$error")
has "an error is placed at its source line" "$out" "app.ts:3:"
requests=$(b list_network_requests 2)
has "a plain query value is kept" "$requests" "page=2"
reqid=$(printf '%s\n' "$requests" | sed -n 's/^reqid=\([0-9]*\) .*api\/orders.*/\1/p' | head -1)
request=$(b get_network_request 2 --reqid "$reqid")
has "an error code in a body is kept" "$request" "E_KEPT"
has "the response body is shown, with its secret masked" "$request" '"accessToken":"<masked>"'
lacks "no planted secret is printed" "$all$console$out$requests$request" "PLANTED"

out=$(b navigate_page 2 --url "$URL/leave"; b list_pages)
lacks "a redirect to another site is not followed" "$out" "https://example.com/)"
out=$(b take_screenshot 2 --filePath ../shot.png)
has "a file outside the captures folder is refused" "$out" "takes a file name with no folder"
b take_screenshot 2 --filePath shot.png >/dev/null
if [ -s "$TMPDIR/tc96-browser-$(id -u)/captures/shot.png" ] && [ ! -e "$FIX/app/shot.png" ]; then ok "a screenshot lands in the captures folder"
else bad "a screenshot lands in the captures folder" "$(ls "$FIX/app")"; fi
out=$(b install_extension /tmp/x)
has "a command outside the list is refused" "$out" "unknown command"

session=$(sed -n 1p "$TMPDIR/tc96-browser-$(id -u)/session")
b stop >/dev/null
sleep 0.5
out=$(pgrep -f -- "$session" || true)
if [ -z "$out" ] && [ "$(b status)" = "not running" ]; then ok "stop leaves nothing running"
else bad "stop leaves nothing running" "$out"; fi

report
