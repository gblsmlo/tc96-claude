#!/usr/bin/env bash
# Keeps the evidence of one investigation (EVID-02, EVID-04), outside the repository.
#
#   evidence.sh new <slug>                        a new folder for the project of the current
#                                                 folder; prints its id.
#   <command> 2>&1 | evidence.sh save <id> <label> '<command>'
#                                                 save what the command printed, secrets masked,
#                                                 and print it back.
#   evidence.sh add <id> <label> <capture> '<how it was taken>'
#                                                 copy a file of the browser's captures folder.
#   evidence.sh show <id> [file]                  the index, or one text file.
#
# Labels: proof, counterproof, return, against, context, verdict.
# Folders: ${XDG_STATE_HOME:-~/.local/state}/tc96/evidence/<id>. Nothing here deletes one.
#
# It reads a pipe instead of running the command itself: skills approve this script in advance, and
# a script that runs its arguments would approve every command with it.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MASK="$HERE/../../browser-inspector/scripts/mask.py"
ROOT="${XDG_STATE_HOME:-$HOME/.local/state}/tc96/evidence"
CAPTURES="${TMPDIR:-/tmp}/tc96-browser-$(id -u)/captures"
LABELS=" proof counterproof return against context verdict "
umask 077

die()  { printf 'error: %s\n' "$1" >&2; exit 1; }
now()  { date -u +%Y-%m-%dT%H:%M:%SZ; }
mask() { python3 -I "$MASK"; }

folder() {
  [[ "${1:-}" =~ ^[0-9]{8}-[0-9]{6}-[a-z0-9-]+$ ]] || die "'${1:-}' is not an id; new prints it"
  [ -d "$ROOT/$1" ] || die "no evidence folder $1"
  DIR="$ROOT/$1"
}

label() {
  case "$LABELS" in *" ${1:-} "*) [ -n "${1:-}" ] && return 0 ;; esac
  die "'${1:-}' is not a label. Labels:$LABELS"
}

next_number() { printf '%02d' $(( $(grep -c '^[0-9][0-9]*-' "$DIR/index.txt") + 1 )); }

record() {  # file, how
  printf '%s  %s  %s\n' "$1" "$(now)" "$(printf '%s' "$2" | tr '\n' ' ' | mask)" >>"$DIR/index.txt"
  printf 'saved: %s\n' "$DIR/$1" >&2
}

new() {
  local id
  [[ "${1:-}" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || die "new takes a slug, like wrong-total"
  id="$(date -u +%Y%m%d-%H%M%S)-$1"
  mkdir -p "$ROOT" || die "cannot create $ROOT"
  mkdir "$ROOT/$id" || die "cannot create $ROOT/$id"
  {
    printf 'project: %s\n' "$PWD"
    printf 'revision: %s\n' "$(git rev-parse HEAD 2>/dev/null || echo none)"
    printf 'changed files: %s\n' "$(git status --short 2>/dev/null | wc -l | tr -d ' ')"
    printf 'created: %s\n\n' "$(now)"
  } >"$ROOT/$id/index.txt"
  printf '%s\n' "$id"
}

save() {
  local name
  folder "${1:-}"; label "${2:-}"
  [ -n "${3:-}" ] || die "save takes the command that repeats the output, after the label"
  [ ! -t 0 ] || die "save reads the output from a pipe: <command> 2>&1 | evidence.sh save ..."
  name="$(next_number)-$2.txt"
  mask >"$DIR/$name" || die "could not mask the output; nothing is kept of it"
  if [ ! -s "$DIR/$name" ]; then printf '[no output]\n' >"$DIR/$name"; fi
  cat "$DIR/$name"
  record "$name" "$3"
}

add() {
  local name
  folder "${1:-}"; label "${2:-}"
  [[ "${3:-}" =~ ^[A-Za-z0-9_-]+\.[a-z0-9.]+$ ]] || die "add takes the name of a capture, with no folder, like after.png"
  [ -f "$CAPTURES/$3" ] && [ ! -L "$CAPTURES/$3" ] || die "no capture $3 in $CAPTURES; they are deleted when a browser starts"
  [ -n "${4:-}" ] || die "add takes how the capture was taken, after its name"
  name="$(next_number)-$2-$3"
  cp "$CAPTURES/$3" "$DIR/$name" || die "could not copy $3"
  record "$name" "$4"
}

show() {
  local file="${2:-index.txt}"
  folder "${1:-}"
  [[ "$file" =~ ^[A-Za-z0-9_-]+(\.[A-Za-z0-9]+)+$ ]] || die "show takes a file name of the index"
  [ -f "$DIR/$file" ] || die "no file $file in $1"
  case "$file" in
    *.txt | *.json) cat "$DIR/$file" ;;
    *) printf 'open it with the Read tool: %s\n' "$DIR/$file" ;;
  esac
  if [ "$file" = index.txt ]; then printf '\nfolder: %s\n' "$DIR"; fi
}

command -v python3 >/dev/null 2>&1 || die "python3 not found; it masks secrets"
[ -f "$MASK" ] || die "the skill browser-inspector is not beside this one: $MASK"
case "${1:-}" in
  new | save | add | show) command="$1"; shift; "$command" "$@" ;;
  "" | -h | --help) sed -n '2,19s/^# \{0,1\}//p' "${BASH_SOURCE[0]}" ;;
  *) die "unknown command: $1. Commands: new, save, add, show" ;;
esac
