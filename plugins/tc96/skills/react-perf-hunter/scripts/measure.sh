#!/usr/bin/env bash
# Measures a React screen in the browser of the skill browser-inspector.
#
#   measure.sh open <url>         open the page with the render probe installed; prints the page number.
#   measure.sh reload <page> <url>  load the page again, probe included.
#   measure.sh record <page> <command> [arguments]
#                                 one action, recorded: start, `<command> <page> [arguments]`, stop.
#                                 `record <page> wait <seconds>` records the page left alone.
#   measure.sh start <page>       begin a recording of several actions.
#   measure.sh stop <page>        end it and print what rendered, why, and how long it took.
#   measure.sh <command> ...      any other command goes to browser.sh (start-browser and
#                                 stop-browser stand for its start and stop).
#
# A recording ends when the page is loaded again. To record a load: open, then `load <page> <url>`.
#   measure.sh load <page> <url>  load the page with the recording already on, wait, and print it.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BROWSER="$HERE/../../browser-inspector/scripts/browser.sh"
[ -f "$BROWSER" ] || { echo "error: the skill browser-inspector is not beside this one: $BROWSER" >&2; exit 1; }

browser() { bash "$BROWSER" "$@"; }
need()    { [ -n "$1" ] || { echo "error: $2" >&2; exit 1; }; }

# The value of the script comes back as a JSON string inside a fenced block.
value() {
  python3 -I -c '
import json, re, sys
text = sys.stdin.read()
found = re.search(r"\x60{3}json\n(\".*\")\n\x60{3}", text, re.S)
print(json.loads(found.group(1)) if found else text.strip())
'
}

install() {  # page, url, script added after the probe
  browser navigate_page "$1" --url "$2" --initScript "$(cat "$HERE/render-probe.js")
${3:-}"
}

probe() {  # start or stop, page
  browser evaluate_script "() => window.__reactProbe ? window.__reactProbe.$1() : 'no probe on this page: use open or reload'" --pageId "$2" | value
}

command="${1:-}"
[ $# -gt 0 ] && shift
case "$command" in
  open)
    need "${1:-}" "open takes a URL"
    out="$(browser new_page "$1")" || { printf '%s\n' "$out"; exit 1; }
    page="$(printf '%s\n' "$out" | sed -n 's/^\([0-9]*\): .*\[selected\].*/\1/p' | head -1)"
    need "$page" "no page was opened: $out"
    install "$page" "$1" >/dev/null || exit 1
    printf 'page: %s\n' "$page" ;;
  reload)
    need "${2:-}" "reload takes a page number and a URL"
    install "$1" "$2" ;;
  load)
    need "${2:-}" "load takes a page number and a URL"
    install "$1" "$2" 'window.__reactProbe.start()' >/dev/null || exit 1
    sleep 1
    probe stop "$1" ;;
  record)
    need "${2:-}" "record takes a page number and a command"
    page="$1"; action="$2"; shift 2
    out="$(probe start "$page")"
    case "$out" in recording*) ;; *) printf '%s\n' "$out" >&2; exit 1 ;; esac
    if [ "$action" = wait ]; then sleep "${1:-5}"
    else browser "$action" "$page" "$@" >&2 || { probe stop "$page" >/dev/null; exit 1; }; fi
    probe stop "$page" ;;
  start | stop)
    need "${1:-}" "$command takes a page number"
    probe "$command" "$1" ;;
  start-browser) browser start "$@" ;;
  stop-browser) browser stop ;;
  "" | -h | --help) sed -n '2,17s/^# \{0,1\}//p' "${BASH_SOURCE[0]}" ;;
  *) browser "$command" "$@" ;;
esac
