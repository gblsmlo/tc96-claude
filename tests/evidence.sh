#!/usr/bin/env bash
# Proves scripts/evidence.sh of the skill claim-challenger in a temporary home: what is kept, masking,
# the labels, the order of the files, and that nothing outside the browser's captures can be copied.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EVIDENCE="$REPO_DIR/plugins/tc96/skills/claim-challenger/scripts/evidence.sh"
PASSED=0; FAILED=0

ok()  { printf 'ok       evidence: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad() { printf 'fail     evidence: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -20 | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "$2" ;; esac; }
lacks() { case "$2" in *"$3"*) bad "$1" "$2" ;; *) ok "$1" ;; esac; }

if ! command -v python3 >/dev/null 2>&1; then echo "skip     evidence: python3 not found"; exit 0; fi

FIX="$(mktemp -d)"
trap 'rm -rf "$FIX"' EXIT
export XDG_STATE_HOME="$FIX/state" TMPDIR="$FIX/tmp"
captures="$TMPDIR/tc96-browser-$(id -u)/captures"
mkdir -p "$captures" "$FIX/project"
printf 'image' >"$captures/before.png"
printf 'private' >"$FIX/private.txt"
ln -s "$FIX/private.txt" "$captures/link.txt"
planted="planted$RANDOM$RANDOM"
git -C "$FIX/project" init -q
git -C "$FIX/project" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init
e() { (cd "$FIX/project" && bash "$EVIDENCE" "$@" 2>&1); }

id="$(e new wrong-total)"
dir="$XDG_STATE_HOME/tc96/evidence/$id"
kept() { (cd "$dir" && printf '%s ' *); }
has "new prints the id of a folder" "$(ls "$XDG_STATE_HOME/tc96/evidence")" "$id"
has "the index has the revision of the code" "$(e show "$id")" "revision: $(git -C "$FIX/project" rev-parse HEAD)"
has "only the owner can open the folder" "$(ls -ld "$dir")" "drwx------"

out="$(printf 'total 010.00\n{"accessToken":"%s"}\n' "$planted" | e save "$id" proof "curl -H 'Authorization: Bearer $planted' localhost")"
has "save prints the output back" "$out" "total 010.00"
has "save keeps the output" "$(e show "$id" 01-proof.txt)" "total 010.00"
printf 'total 30\n' | e save "$id" counterproof 'curl localhost' >/dev/null
printf '' | e save "$id" against 'grep x y' >/dev/null
has "a command that printed nothing is kept as such" "$(e show "$id" 03-against.txt)" "[no output]"
e add "$id" proof before.png 'take_screenshot 2' >/dev/null
index="$(e show "$id")"
has "files are numbered in the order they were seen" "$(kept)" "01-proof.txt 02-counterproof.txt 03-against.txt 04-proof-before.png"
has "the index has the command that repeats each one" "$index" "curl localhost"
has "an image is opened by its path" "$(e show "$id" 04-proof-before.png)" "$dir/04-proof-before.png"
lacks "no secret is kept, in an output or in a command" "$(cat "$dir"/*.txt)$out" "$planted"

has "an unknown label is refused" "$(printf 'x' | e save "$id" evidence cmd)" "is not a label"
has "an output with no command is refused" "$(printf 'x' | e save "$id" proof)" "command that repeats"
has "an id outside the folder is refused" "$(printf 'x' | e save ../../x proof cmd)" "is not an id"
has "a file outside the captures is refused" "$(e add "$id" proof ../../../private.txt how)" "with no folder"
has "a link in the captures is refused" "$(e add "$id" proof link.txt how)" "no capture link.txt"
has "show does not leave the folder" "$(e show "$id" ../index.txt)" "file name of the index"
has "nothing refused was kept" "$(kept)" "01-proof.txt 02-counterproof.txt 03-against.txt 04-proof-before.png index.txt "

printf 'evidence: %d passed, %d failed\n' "$PASSED" "$FAILED"
[ "$FAILED" -eq 0 ]
