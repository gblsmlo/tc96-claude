#!/usr/bin/env bash
# Start a project's Storybook only while an agent needs it, and stop it afterwards.
#
#   storybook-server.sh start        run the dev server in the foreground (call it as a
#                                    background task). If the port already answers, it
#                                    reuses that server and exits: a Storybook this script
#                                    did not start is never stopped by it.
#   storybook-server.sh wait         block until the server answers, or fail.
#   storybook-server.sh stories [s]  list story ids (id, title, name), filtered by s.
#   storybook-server.sh status       say whether a managed server is running.
#   storybook-server.sh stop         stop the server this script started (whole process
#                                    tree), if any. Silent no-op otherwise.
#   storybook-server.sh stop --hook  same, reading the hook event JSON on stdin. Declared
#                                    as the Stop hook (SubagentStop) of the storybook-check
#                                    agent, so the server dies with the agent even when
#                                    the agent forgets, fails or runs in the background.
#
# Command and port, in this order:
#   1. STORYBOOK_CMD / STORYBOOK_PORT;
#   2. .claude/launch.json at the project root: the configuration named
#      $STORYBOOK_CONFIG (default "storybook"), else the first whose name has
#      "storybook" in it (runtimeExecutable + runtimeArgs, port, cwd);
#   3. the "storybook" script of package.json (bun run, or npm run without bun.lock),
#      port 6006.
# State: ${TMPDIR:-/tmp}/claude-storybook-server/<project>. Debug: STORYBOOK_SERVER_LOG=/path.
set -uo pipefail
log() { [ -n "${STORYBOOK_SERVER_LOG:-}" ] && printf '%s\t%s\n' "$(date +%T)" "$*" >> "$STORYBOOK_SERVER_LOG"; return 0; }

mode="${1:-}"; arg="${2:-}"
cwd="$PWD"
if [ "$mode" = stop ] && [ "$arg" = --hook ]; then
  input=$(cat)
  c=$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null); [ -n "$c" ] && cwd="$c"
fi
cd "$cwd" 2>/dev/null || exit 0
# Project root: the git top level, else the nearest folder with a .claude/, else cwd.
root=$(git rev-parse --show-toplevel 2>/dev/null) || {
  root="$cwd"; d="$cwd"
  while [ "$d" != / ]; do [ -d "$d/.claude" ] && { root="$d"; break; }; d=$(dirname "$d"); done
}

state_dir="${TMPDIR:-/tmp}/claude-storybook-server"
state="$state_dir/$(printf '%s' "$root" | cksum | cut -d' ' -f1)"
read_state() { [ -f "$state" ] && sed -n "s/^$1=//p" "$state" | tail -1; }
started_at() { ps -o lstart= -p "$1" 2>/dev/null | sed 's/^ *//'; }
port_open() { (exec 3<>"/dev/tcp/localhost/$1") 2>/dev/null; }

# --- resolve command, port and working directory ------------------------------------
cmd=(); port="${STORYBOOK_PORT:-}"; run_dir="$root"
resolve() {
  if [ -n "${STORYBOOK_CMD:-}" ]; then
    cmd=(bash -c "$STORYBOOK_CMD"); port="${port:-6006}"; return 0
  fi
  local launch="$root/.claude/launch.json"
  if [ -f "$launch" ] && command -v jq >/dev/null 2>&1; then
    local conf
    conf=$(sed 's#^[[:space:]]*//.*##' "$launch" | jq -c --arg n "${STORYBOOK_CONFIG:-storybook}" '
      (.configurations // []) as $c
      | ([$c[] | select(.name == $n)] + [$c[] | select((.name // "") | ascii_downcase | contains("storybook"))])
      | first // empty' 2>/dev/null)
    if [ -n "$conf" ]; then
      local exe; exe=$(jq -r '.runtimeExecutable // empty' <<<"$conf")
      if [ -n "$exe" ]; then
        mapfile -t cmd < <(jq -r '[.runtimeExecutable] + (.runtimeArgs // []) | .[]' <<<"$conf")
        port="${port:-$(jq -r '.port // empty' <<<"$conf")}"
        local d; d=$(jq -r '.cwd // empty' <<<"$conf"); [ -n "$d" ] && run_dir="$root/$d"
        port="${port:-6006}"; return 0
      fi
    fi
  fi
  if [ -f "$root/package.json" ] && jq -e '.scripts.storybook' "$root/package.json" >/dev/null 2>&1; then
    if [ -f "$root/bun.lock" ] || [ -f "$root/bun.lockb" ]; then cmd=(bun run storybook); else cmd=(npm run storybook); fi
    port="${port:-6006}"; return 0
  fi
  return 1
}

# Port of the server this script manages, else the configured one.
current_port() { local p; p=$(read_state port); [ -n "$p" ] && { echo "$p"; return; }; resolve >/dev/null 2>&1; echo "${port:-6006}"; }

# Kill a process and all its descendants (children are collected first: they are
# reparented once their parent dies).
kill_tree() {
  local sig="$1" pid="$2" kids k
  kids=$(pgrep -P "$pid" 2>/dev/null)
  for k in $kids; do kill_tree "$sig" "$k"; done
  kill "-$sig" "$pid" 2>/dev/null
}
tree_pids() {
  local pid="$1" k; echo "$pid"
  for k in $(pgrep -P "$pid" 2>/dev/null); do tree_pids "$k"; done
}

case "$mode" in
start)
  resolve || { echo "start: no Storybook found (no STORYBOOK_CMD, no storybook entry in .claude/launch.json, no \"storybook\" script in package.json)"; exit 1; }
  if port_open "$port"; then
    echo "reuse: something already listens on :$port. Not started here, so it will not be stopped here."
    log "reuse :$port $root"; exit 0
  fi
  mkdir -p "$state_dir" || { echo "start: cannot write $state_dir"; exit 1; }
  printf 'pid=%s\nport=%s\nroot=%s\nstarted=%s\n' "$$" "$port" "$root" "$(started_at $$)" > "$state"
  echo "start: ${cmd[*]} (in $run_dir, port $port, pid $$)"
  log "start pid=$$ :$port $root"
  cd "$run_dir" || exit 1
  exec "${cmd[@]}"
  ;;
wait)
  p=$(current_port); limit="${STORYBOOK_WAIT_TIMEOUT:-180}"; pid=$(read_state pid)
  for ((i = 0; i < limit; i++)); do
    if command -v curl >/dev/null 2>&1; then
      curl -fsS -o /dev/null --max-time 2 "http://localhost:$p/index.json" 2>/dev/null && { echo "ready: http://localhost:$p"; exit 0; }
    elif port_open "$p"; then echo "ready: http://localhost:$p"; exit 0
    fi
    if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; then
      echo "wait: the server (pid $pid) exited before answering on :$p. Read the background task's output."; exit 1
    fi
    sleep 1
  done
  echo "wait: no answer on http://localhost:$p/index.json after ${limit}s"; exit 1
  ;;
stories)
  p=$(current_port)
  curl -fsS --max-time 10 "http://localhost:$p/index.json" 2>/dev/null \
    | jq -r --arg f "$arg" '.entries // .stories // {} | to_entries[] | .value
        | select((.type // "story") == "story")
        | select($f == "" or ((.id + " " + (.title // "") + " " + (.name // "")) | ascii_downcase | contains($f | ascii_downcase)))
        | [.id, (.title // ""), (.name // "")] | @tsv' \
    || { echo "stories: could not read http://localhost:$p/index.json"; exit 1; }
  ;;
status)
  pid=$(read_state pid); p=$(current_port)
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then echo "running: pid $pid on :$p (started by this script)"
  elif port_open "$p"; then echo "running: something listens on :$p (not started by this script)"
  else echo "stopped: nothing on :$p"; fi
  ;;
stop)
  hook=$([ "$arg" = --hook ] && echo 1 || echo 0)
  say() { [ "$hook" = 1 ] || echo "$*"; }
  [ -f "$state" ] || { say "stop: no server started by this script for $root"; log "stop: no state $root"; exit 0; }
  pid=$(read_state pid); p=$(read_state port); started=$(read_state started)
  if [ -z "$pid" ] || ! kill -0 "$pid" 2>/dev/null; then
    rm -f "$state"; say "stop: already stopped"; log "stop: already gone $root"; exit 0
  fi
  if [ "$(started_at "$pid")" != "$started" ]; then
    rm -f "$state"; say "stop: pid $pid is now another process; left alone"; log "stop: pid reused $pid"; exit 0
  fi
  pids=$(tree_pids "$pid")
  kill_tree TERM "$pid"
  for _ in $(seq 1 20); do
    alive=0; for x in $pids; do kill -0 "$x" 2>/dev/null && alive=1; done
    [ "$alive" = 0 ] && break; sleep 0.5
  done
  for x in $pids; do kill -KILL "$x" 2>/dev/null; done
  rm -f "$state"
  if port_open "$p"; then say "stop: stopped pid $pid, but :$p still answers"; else say "stop: stopped pid $pid; :$p is free"; fi
  log "stop pid=$pid :$p hook=$hook"
  exit 0
  ;;
*)
  echo "usage: storybook-server.sh start | wait | stories [filter] | status | stop [--hook]"; exit 2
  ;;
esac
