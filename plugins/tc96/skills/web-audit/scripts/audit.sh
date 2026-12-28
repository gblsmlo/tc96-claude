#!/usr/bin/env bash
# Audits a page in the browser of the skill browser-inspector, with live indicators on the page.
#
#   audit.sh start-browser [--hidden] [--allow <origin>]...
#                                  a Chrome window the person can watch and use; --hidden opens none.
#   audit.sh open <url> [--react] [--baseline <name>]
#                                  open the page with the widget, nothing cached; prints the page number. --react adds
#                                  the render probe; --baseline shows the numbers of a saved report.
#   audit.sh load <page> <url> [--react] [--baseline <name>]
#                                  load it again, widget included: a new measurement.
#   audit.sh reload <page> [--react] [--baseline <name>]
#                                  the address it is at, with nothing from the cache; keeps the sign-in.
#   audit.sh widget <page>         put the widget in a page that is already loaded.
#   audit.sh step <page> <text>    say on the widget what is being audited.
#   audit.sh report <page> [<name>]
#                                  print what was measured; with a name, save it too.
#   audit.sh read [<name>]         the same, for a report copied from the widget, on standard input.
#   audit.sh routes <page>         the routes the router of the page knows, and what each one has.
#   audit.sh go <page> <path>      change to another route inside the app and print what it took: a real click
#                                  on a link to it, else the router.
#   audit.sh repeat <page> <from-url> <path> <name>
#                                  the same change three times, each with nothing in the cache; saves
#                                  <name>-1 to <name>-3.
#   audit.sh a11y <page> [mobile]  Lighthouse on the page as it is; its scores go to the widget.
#   audit.sh compare <name> <name> two saved reports, before and after.
#   audit.sh result <audit>        save the audit: the findings come as JSON on standard input, the numbers
#                                  from the saved reports it names. Prints the path of its result.json.
#   audit.sh page <audit> [--open] write the page of a saved audit beside its result.json; --open shows
#                                  it in the person's browser.
#   audit.sh results               the audits saved so far.
#   audit.sh stop-browser          stop it.
#   audit.sh <command> ...         any other command goes to browser.sh (click, emulate, press_key...).
#
# Saved under ${XDG_STATE_HOME:-~/.local/state}/tc96/audits: a report as <name>.json, an audit as
# <audit>/result.json with its index.html. Nothing here deletes one.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BROWSER="$HERE/../../browser-inspector/scripts/browser.sh"
PROBE="$HERE/../../react-perf-hunter/scripts/render-probe.js"
SAVED="${XDG_STATE_HOME:-$HOME/.local/state}/tc96/audits"
umask 077

die()     { printf 'error: %s\n' "$1" >&2; exit 1; }
browser() { bash "$BROWSER" "$@"; }
browser_whole() { TC96_BROWSER_MAX_CHARS=2000000 bash "$BROWSER" "$@"; }  # an answer another script reads
[ -f "$BROWSER" ] || die "the skill browser-inspector is not beside this one: $BROWSER"

saved() {  # name; prints its path
  [[ "${1:-}" =~ ^[a-z0-9]+([.-][a-z0-9]+)*$ ]] || die "'${1:-}' is not a name for a report; use one like home-before"
  printf '%s/%s.json' "$SAVED" "$1"
}

in_page() {  # page, script
  browser_whole evaluate_script "$2" --pageId "$1"
}

aside() {  # page; the panel lets the mouse through for 3 s
  in_page "$1" "() => window.__tc96Audit?.aside() ?? 'no widget'"
}

load() {  # page, url or empty for a reload with no cache, options
  local page="$1" url="$2" file setup="" probe=""
  shift 2
  while [ $# -gt 0 ]; do
    case "$1" in
      --react) probe="$(cat "$PROBE")" || die "the skill react-perf-hunter is not beside this one: $PROBE"; shift ;;
      --baseline)
        file="$(saved "${2:-}")" || exit 1
        [ -f "$file" ] || die "no saved report $2"
        setup="window.__tc96AuditSetup = { baseline: $(python3 -I "$HERE/report.py" metrics "$file") }"
        shift 2 ;;
      *) die "unknown option: $1" ;;
    esac
  done
  if [ -n "$url" ]; then set -- --url "$url"; else set -- --type reload --ignoreCache; fi
  browser navigate_page "$page" "$@" --initScript "$setup
$probe
$(cat "$HERE/audit-widget.js")"
}

command="${1:-}"
[ $# -gt 0 ] && shift
case "$command" in
  start-browser)
    window=--headed; args=()
    for arg in "$@"; do if [ "$arg" = --hidden ]; then window=""; else args+=("$arg"); fi; done
    if [ -n "$window" ] && [ "$(uname)" = Linux ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
      die "no screen to show a window on; use start-browser --hidden"
    fi
    browser start ${window:+"$window"} --resources ${args[@]+"${args[@]}"} ;;
  stop-browser) browser stop ;;
  open)
    [ -n "${1:-}" ] || die "open takes a URL"
    # Page 1 is the blank tab Chrome starts with: a new tab would load the address before the widget.
    out="$(load 1 "$@")" || { printf '%s\n' "$out"; exit 1; }
    printf 'page: 1\n' ;;
  load)
    [ -n "${2:-}" ] || die "load takes a page number and a URL"
    load "$@" ;;
  reload)
    [ -n "${1:-}" ] || die "reload takes a page number"
    page="$1"; shift
    load "$page" "" "$@" ;;
  widget)
    [ -n "${1:-}" ] || die "widget takes a page number"
    in_page "$1" "() => { $(cat "$HERE/audit-widget.js")
      return 'the widget is on the page' }" ;;
  step)
    [ -n "${2:-}" ] || die "step takes a page number and a text"
    in_page "$1" "() => window.__tc96Audit?.step($(python3 -I -c 'import json, sys; print(json.dumps(sys.argv[1]))' "$2")) ?? 'no widget on this page: use load or widget'" ;;
  report)
    [ -n "${1:-}" ] || die "report takes a page number"
    file=-
    if [ -n "${2:-}" ]; then file="$(saved "$2")" || exit 1; mkdir -p "$SAVED"; fi
    in_page "$1" "() => window.__tc96Audit?.report() ?? 'no widget on this page: use load or widget'" |
      python3 -I "$HERE/report.py" print "$file" ;;
  read)
    file=-
    if [ -n "${1:-}" ]; then file="$(saved "$1")" || exit 1; mkdir -p "$SAVED"; fi
    python3 -I "$HERE/report.py" print "$file" ;;
  routes)
    [ -n "${1:-}" ] || die "routes takes a page number"
    in_page "$1" "() => window.__tc96Audit?.router() ?? 'no widget on this page: use load or widget'" |
      python3 -I "$HERE/report.py" routes ;;
  repeat)
    [ -n "${4:-}" ] || die "repeat takes a page number, the address to begin at, a path and a name"
    saved "$4-1" >/dev/null || exit 1
    for turn in 1 2 3; do
      load "$1" "$2" >/dev/null && load "$1" "" --react >/dev/null || die "$2 could not be loaded"
      in_page "$1" "() => window.__tc96Audit.quiet()" >/dev/null
      in_page "$1" "() => window.__tc96Audit.step('Change to ' + $(python3 -I -c 'import json, sys; print(json.dumps(sys.argv[1]))' "$3") + ', $turn of 3')" >/dev/null
      bash "$0" go "$1" "$3" | sed "s/^/$turn: /"
      bash "$0" report "$1" "$4-$turn" >/dev/null
    done ;;
  go)
    [[ "${2:-}" == /* ]] || die "go takes a page number and a path that begins with /"
    seen="$(in_page "$1" "() => window.__tc96Audit?.seen() ?? 'none'" | sed -n 's/^\([0-9][0-9]*\)$/\1/p')"
    [ -n "$seen" ] || die "no widget on page $1: use load or widget"
    uid="$(browser_whole take_snapshot "$1" | python3 -I "$HERE/report.py" link "$2")"
    if [ -n "$uid" ]; then
      printf 'by a click on its link\n'
      aside "$1" >/dev/null
      browser click "$1" "$uid" >/dev/null || die "the link could not be clicked"
    else
      printf 'no link to it here, so by the router: the time to content is not measured\n'
      went="$(in_page "$1" "() => { const router = window.__TSR_ROUTER__; if (!router?.history) return 'no router'; router.history.push($(python3 -I -c 'import json, sys; print(json.dumps(sys.argv[1]))' "$2")); return 'gone' }")"
      [[ "$went" == *gone* ]] || die "this app has no router the script can use; open the path with load"
    fi
    in_page "$1" "() => window.__tc96Audit?.change($seen) ?? 'the link loaded a whole new page'" | python3 -I "$HERE/report.py" change "$2" ;;
  a11y)
    [ -n "${1:-}" ] || die "a11y takes a page number"
    out="$(browser lighthouse_audit "$1" --mode snapshot --device "${2:-desktop}")" || { printf '%s\n' "$out"; exit 1; }
    printf '%s\n' "$out"
    score="$(printf '%s\n' "$out" | sed -n 's/^.*[Aa]ccessibility: *\([0-9]*\).*/\1/p' | head -1)"
    [ -z "$score" ] || in_page "$1" "() => window.__tc96Audit?.score('Lighthouse a11y', $score) ?? 'no widget'" >/dev/null ;;
  compare)
    before="$(saved "${1:-}")" || exit 1
    after="$(saved "${2:-}")" || exit 1
    python3 -I "$HERE/report.py" compare "$before" "$after" ;;
  result)
    file="$(saved "${1:-}")" || exit 1
    mkdir -p "${file%.json}" && python3 -I "$HERE/result.py" save "${file%.json}" "$SAVED" ;;
  page)
    file="$(saved "${1:-}")" || exit 1
    out="$(python3 -I "$HERE/result.py" page "${file%.json}" "$HERE/report-page.html")" || exit 1
    printf 'page: %s\n' "$out"
    if [ "${2:-}" = --open ]; then
      if command -v xdg-open >/dev/null 2>&1; then xdg-open "$out" >/dev/null 2>&1; else open "$out"; fi ||
        die "no browser could be opened; open the file by hand"
    fi ;;
  results) python3 -I "$HERE/result.py" list "$SAVED" ;;
  "" | -h | --help) sed -n '2,39s/^# \{0,1\}//p' "${BASH_SOURCE[0]}" ;;
  click | hover | drag)
    if out="$(browser "$command" "$@" 2>&1)"; then
      printf '%s\n' "$out"
    elif [ -n "${1:-}" ] && [[ "$(aside "$1" 2>/dev/null)" == *'"aside"'* ]]; then
      browser "$command" "$@"
    else
      printf '%s\n' "$out" >&2; exit 1
    fi ;;
  *) browser "$command" "$@" ;;
esac
