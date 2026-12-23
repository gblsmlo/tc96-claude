#!/usr/bin/env bash
# One headless Chrome at a time, for the skill browser-inspector.
#
#   browser.sh up <url>                      the HTTP status of the page, or a refusal.
#   browser.sh start [--allow <origin>]...   start Chrome with a temporary profile. It opens local
#                                            addresses and each --allow origin, nothing else.
#   browser.sh <tool> [arguments]            one command of the chrome-devtools CLI, from the list
#                                            in TOOLS, with secrets masked in what it prints.
#   browser.sh save <name> <text>            write a file into the captures folder (a fake body).
#   browser.sh status                        the running session, or "not running".
#   browser.sh stop                          stop it. Captures stay until the next start.
#
# The CLI is installed once, at the pinned version, under ${XDG_CACHE_HOME:-~/.cache}/tc96.
# Exit codes: 0 done, 1 the tool or the setup failed, 2 refused by a rule or by the state.
set -uo pipefail

VERSION=1.17.0
IDLE=10m
MAX_CHARS=20000
MIN_CHROME=149   # --allowedUrlPattern does nothing before this version
TOOLS=" new_page navigate_page list_pages select_page close_page resize_page emulate handle_dialog \
click fill hover drag press_key type_text \
take_snapshot take_screenshot list_console_messages get_console_message list_network_requests \
get_network_request get_css_styles evaluate_script set_logpoints mock_network remove_network_mock \
performance_start_trace performance_stop_trace performance_analyze_insight lighthouse_audit "

STATE="${TMPDIR:-/tmp}/tc96-browser-$(id -u)"
CAPTURES="$STATE/captures"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/tc96/chrome-devtools-mcp-$VERSION"
CLI="$CACHE/node_modules/chrome-devtools-mcp/out/Default/gen/src/bin/chrome-devtools.js"
export CHROME_DEVTOOLS_MCP_NO_USAGE_STATISTICS=1

die()     { printf 'error: %s\n' "$1" >&2; exit 1; }
blocked() { printf 'Blocked: %s Rule %s (browser-inspector/SKILL.md). Fix: %s\n' "$1" "$2" "$3" >&2; exit 2; }
cli()     { node "$CLI" "$@"; }

session_id()  { [ -f "$STATE/session" ] && sed -n 1p "$STATE/session"; }
session_dir() { [ -f "$STATE/session" ] && sed -n 2p "$STATE/session"; }

# A tool called after the daemon ended would start a new one with no allowlist and no redaction.
running() {
  local id
  id="$(session_id)"
  [ -n "$id" ] && [ -f "$CLI" ] || return 1
  case "$(cli status --sessionId="$id" 2>/dev/null)" in *"daemon is running"*) return 0 ;; esac
  return 1
}

is_local() {
  case "$1" in *@*) return 1 ;; esac
  [[ "$1" =~ ^https?://(localhost|127\.0\.0\.1)(:[0-9]+)?([/?#]|$) ]]
}

is_allowed() {
  local origin
  is_local "$1" && return 0
  [ -f "$STATE/allow" ] || return 1
  while IFS= read -r origin; do
    case "$1" in "$origin" | "$origin"/* | "$origin"\?* | "$origin"\#*) return 0 ;; esac
  done <"$STATE/allow"
  return 1
}

check_url() {
  is_allowed "$1" ||
    blocked "$1 is not a local address." BROWSE-01 \
      "use the local app, or, when the person named this address, start with --allow <origin>."
}

mask() {
  python3 -I -c '
import re, sys
limit, full = int(sys.argv[1]), sys.argv[2]
text = sys.stdin.buffer.read().decode("utf-8", "replace")
name = (r"(?:[\w-]*(?:token|secret|passw(?:or)?d|pwd|api[-_]?key|access[-_]?key|private[-_]?key|credential|jwt"
        r"|signature|session[-_]?id)[\w-]*|auth|authorization|sid|sig|session|cookie|set-cookie)")
rules = [
    (r"(?im)^(\W*(?:proxy-)?(?:authorization|cookie|set-cookie|x-api-key)\s*:\s*)(?!<redacted>).+$", r"\1<masked>"),
    (r"(?i)((?:^|[?&;\s\"\x27])(?:%s|code)=)[^&\s\"\x27#)]+" % name, r"\1<masked>"),
    (r"(?i)(\\?\"%s\\?\"\s*:\s*\\?\")[^\"\\]+" % name, r"\1<masked>"),
    (r"(?i)\b(bearer\s+)[\w.~+/=-]{6,}", r"\1<masked>"),
    (r"\beyJ[\w-]+\.[\w-]+\.[\w-]*", "<masked>"),
]
text = re.sub(r"(?m)^## (?:Third-party developer|WebMCP) tools\nNo .* available\.\n?", "", text)
for pattern, replacement in rules:
    text = re.sub(pattern, replacement, text)
if len(text) > limit:
    with open(full, "w", encoding="utf-8") as out:
        out.write(text)
    text = "%s\n[...] cut at %d of %d characters; all of it: %s\n" % (text[:limit], limit, len(text), full)
sys.stdout.write(text)
' "$MAX_CHARS" "$CAPTURES/last-output.txt"
}

install_cli() {
  [ -f "$CLI" ] && return 0
  command -v npm >/dev/null 2>&1 || die "npm not found; it installs chrome-devtools-mcp@$VERSION into $CACHE"
  printf 'installing chrome-devtools-mcp@%s into %s\n' "$VERSION" "$CACHE" >&2
  mkdir -p "$CACHE" && printf '{ "private": true }\n' >"$CACHE/package.json"
  npm install --prefix "$CACHE" --ignore-scripts --no-audit --no-fund --save-exact \
    "chrome-devtools-mcp@$VERSION" >&2 || die "npm could not install chrome-devtools-mcp@$VERSION"
  [ -f "$CLI" ] || die "chrome-devtools-mcp@$VERSION has no file $CLI"
}

start() {
  local id origin major out args=() origins=()
  while [ $# -gt 0 ]; do
    case "$1" in
      --allow)
        [[ "${2:-}" =~ ^https?://[A-Za-z0-9.-]+(:[0-9]+)?$ ]] ||
          die "--allow takes an origin with no path, like https://staging.example.com"
        origins+=("$2"); shift 2 ;;
      *) die "unknown option of start: $1" ;;
    esac
  done
  command -v node >/dev/null 2>&1 || die "node not found"
  command -v python3 >/dev/null 2>&1 || die "python3 not found; it masks secrets in the output"
  if running; then
    blocked "a browser is already running, started from $(session_dir)." BROWSE-07 \
      "use it if this run started it; else wait: it stops after $IDLE without a command."
  fi
  install_cli

  (umask 077 && mkdir -p "$STATE") || die "cannot create $STATE"
  [ -O "$STATE" ] && [ ! -L "$STATE" ] || die "$STATE belongs to someone else"
  rm -rf "$CAPTURES" "$STATE/session" "$STATE/allow"
  (umask 077 && mkdir -p "$CAPTURES")
  : >"$STATE/allow"

  for origin in http://localhost http://127.0.0.1 https://localhost https://127.0.0.1; do
    args+=("--allowedUrlPattern=$origin:*/*" "--allowedUrlPattern=ws${origin#http}:*/*")
  done
  if [ "${#origins[@]}" -gt 0 ]; then
    for origin in "${origins[@]}"; do
      printf '%s\n' "$origin" >>"$STATE/allow"
      args+=("--allowedUrlPattern=$origin/*" "--allowedUrlPattern=ws${origin#http}/*")
    done
  fi

  id="$(node -p 'crypto.randomUUID()')"
  printf '%s\n%s\n' "$id" "$PWD" >"$STATE/session"
  out="$(cli start --sessionId="$id" --headless --isolated --idleTimeout="$IDLE" --workspace="$CAPTURES" \
    --no-usage-statistics --no-performance-crux --redactNetworkHeaders "${args[@]}" 2>&1)" ||
    { stop >/dev/null; die "Chrome did not start: $out"; }

  out="$(cli evaluate_script '() => navigator.userAgent' --pageId 1 --sessionId="$id" 2>&1)"
  major="$(printf '%s' "$out" | sed -n 's/.*Chrome\/\([0-9]*\).*/\1/p' | head -1)"
  if [ -z "$major" ]; then stop >/dev/null; die "Chrome did not answer: $out"; fi
  if [ "$major" -lt "$MIN_CHROME" ]; then
    stop >/dev/null
    die "Chrome $major cannot limit the addresses it opens; update it to $MIN_CHROME or later"
  fi
  printf 'started: Chrome %s, headless, temporary profile\ncaptures: %s\nallowed: local addresses' "$major" "$CAPTURES"
  [ "${#origins[@]}" -gt 0 ] && printf ', %s' "${origins[@]}"
  printf '\n'
}

stop() {
  local id
  id="$(session_id)"
  if [ -n "$id" ] && [ -f "$CLI" ]; then
    cli stop --sessionId="$id" >/dev/null 2>&1
    if running; then die "the browser did not stop; session $id"; fi
  fi
  rm -f "$STATE/session" "$STATE/allow"
  printf 'stopped\n'
}

status() {
  if running; then printf 'running: started from %s\ncaptures: %s\n' "$(session_dir)" "$CAPTURES"
  else printf 'not running\n'; fi
}

up() {
  local code
  [ -n "${1:-}" ] || die "up takes a URL"
  check_url "$1"
  code="$(curl -s -o /dev/null -m 10 -w '%{http_code}' -- "$1")" || { printf 'down: nothing answers at %s\n' "$1"; exit 1; }
  printf 'up: HTTP %s\n' "$code"
}

save() {
  [[ "${1:-}" =~ ^[A-Za-z0-9_-]+\.[a-z]+$ ]] || die "save takes a file name with no folder, like empty.json"
  running || die "no browser is running; run start first"
  printf '%s' "${2:-}" >"$CAPTURES/$1" && printf 'saved: %s\n' "$CAPTURES/$1"
}

# --workspace does not stop the CLI from writing into the folder it is called from, so every file
# option takes a plain name and lands in the captures folder.
tool() {
  local name="$1" arg option value out rc args=()
  shift
  case "$TOOLS" in *" $name "*) ;; *) die "unknown command: $name. Commands: up, start, save, status, stop,$TOOLS" ;; esac
  running || die "no browser is running; run start first. It stops after $IDLE without a command."
  [ "$name" != new_page ] || check_url "${1:-}"
  while [ $# -gt 0 ]; do
    arg="$1"; shift
    case "$arg" in --*) ;; *) args+=("$arg"); continue ;; esac
    option="$(printf '%s' "${arg%%=*}" | tr -d - | tr '[:upper:]' '[:lower:]')"
    case "$option" in
      sessionid) die "this script chooses the session; drop $arg" ;;
      requestfilepath | responsefilepath) die "a body saved to a file is not masked; drop $arg and read it in the output" ;;
      url | upstream | filepath | sourcepath | body | outputdirpath) ;;
      *) args+=("$arg"); continue ;;
    esac
    case "$arg" in
      *=*) value="${arg#*=}" ;;
      *) [ $# -gt 0 ] || die "$arg takes a value"; value="$1"; shift ;;
    esac
    case "$option" in
      url | upstream) check_url "$value" ;;
      *)
        value="${value#"$CAPTURES"/}"
        [[ "$value" =~ ^[A-Za-z0-9_-][A-Za-z0-9._-]*$ ]] ||
          die "${arg%%=*} takes a file name with no folder; the file goes to $CAPTURES"
        value="$CAPTURES/$value" ;;
    esac
    args+=("${arg%%=*}" "$value")
  done
  if [ "$name" = lighthouse_audit ]; then
    case " ${args[*]:-} " in *outputDirPath*) ;; *) args+=(--outputDirPath "$CAPTURES/lighthouse") ;; esac
  fi
  out="$(cd "$CAPTURES" && cli "$name" ${args[@]+"${args[@]}"} --sessionId="$(session_id)" 2>&1)"
  rc=$?
  printf '%s\n' "$out" | mask
  case "$out" in
    *ERR_INTERNET_DISCONNECTED*)
      printf 'note: ERR_INTERNET_DISCONNECTED is what this session shows for an address outside the allowed ones.\n' ;;
  esac
  return "$rc"
}

case "${1:-}" in
  up | start | stop | status | save) command="$1"; shift; "$command" "$@" ;;
  "" | -h | --help) sed -n '2,16s/^# \{0,1\}//p' "${BASH_SOURCE[0]}" ;;
  *) tool "$@" ;;
esac
