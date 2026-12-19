#!/usr/bin/env bash
# Runs every probe family once and prints the hits grouped by severity (id-map.md lookup).
#   review.sh --base <ref>      files = git diff --name-only <ref>...HEAD
#   review.sh <files-or-dirs...>
# A hit is a lead, never a finding: read the passage first. Read-only; stdin of every child is closed.
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SKILLS="$(cd "$HERE/../.." && pwd)"
MAP="$HERE/../references/id-map.md"
ID_RE='(REACT|RHF|TSQ|TSR)-[A-Z0-9]+-[0-9]+'
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

if [ "${1:-}" = "--base" ]; then
  [ -n "${2:-}" ] || { echo "usage: review.sh --base <ref> | review.sh <files...>"; exit 2; }
  top="$(git rev-parse --show-toplevel </dev/null)" || exit 2
  while IFS= read -r f; do [ -f "$top/$f" ] && echo "$top/$f"; done \
    < <(git diff --name-only "$2"...HEAD </dev/null) >"$TMP/all"
elif [ $# -gt 0 ]; then
  for p in "$@"; do
    if [ -d "$p" ]; then find "$(realpath "$p")" -type f </dev/null; else [ -f "$p" ] && realpath "$p"; fi
  done >"$TMP/all"
else
  echo "usage: review.sh --base <ref> | review.sh <files...>"; exit 2
fi
grep -E '\.(tsx?|jsx?)$' "$TMP/all" | sort -u >"$TMP/files"
if [ ! -s "$TMP/files" ]; then echo "scope: no .ts/.tsx/.js/.jsx file; nothing to probe"; exit 0; fi

common="$(dirname "$(head -n1 "$TMP/files")")"
while ! awk -v d="$common/" 'index($0, d) != 1 { bad = 1 } END { exit bad }' "$TMP/files"; do
  common="$(dirname "$common")"
done

printf '== Scope: %s file(s), probed from %s\n' "$(wc -l <"$TMP/files")" "$common"
sed 's/^/   /' "$TMP/files"

has_tanstack=0
grep -q '@tanstack/' package.json 2>/dev/null </dev/null && has_tanstack=1
while IFS= read -r f; do grep -q '@tanstack/' "$f" </dev/null && has_tanstack=1; done <"$TMP/files"

: >"$TMP/hits"
family() {  # family <label> <script> [extra args]
  local label="$1" script="$2"; shift 2
  if [ ! -f "$script" ]; then echo "skipped: $label"; return; fi
  bash "$script" "$common" "$@" </dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g' >"$TMP/out.$label"
  if [ "$label" = "rules-of-react" ]; then
    printf '\n== Environment (probe 0 of rules-of-react)\n'
    awk '/^== 0\./ { on = 1; next } /^== 1\./ { on = 0 } on' "$TMP/out.$label"
  fi
  awk -v label="$label" -v files="$TMP/files" -v idre="$ID_RE" '
    BEGIN { while ((getline f < files) > 0) want[f] = 1 }
    /^== / { hid = ""; if (match($0, idre)) hid = substr($0, RSTART, RLENGTH); next }
    {
      line = $0; sub(/^ +/, "", line)
      if (line !~ /^[^ ]+\.(tsx?|jsx?)(:[0-9]+)?(:|$| )/) next
      path = line; sub(/:.*$/, "", path); sub(/ .*$/, "", path)
      loc = line; ln = ""
      if (match(line, /^[^ ]+\.(tsx?|jsx?):[0-9]+/)) { ln = substr(line, RSTART, RLENGTH); sub(/^.*:/, "", ln) }
      cmd = "realpath \"" path "\" 2>/dev/null"; cmd | getline abs; close(cmd)
      if (abs == "" || !(abs in want)) { abs = ""; next }
      id = hid
      if (match(line, idre)) id = substr(line, RSTART, RLENGTH)
      if (id == "") id = "-"
      printf "%s\t%s\t%s\t%s\n", id, abs, (ln == "" ? "-" : ln), label
      abs = ""
    }' "$TMP/out.$label" >>"$TMP/hits"
}

family rules-of-react "$HERE/probes.sh"
family structure      "$SKILLS/react-structure/scripts/import-probes.sh"
family best-practices "$SKILLS/react-best-practices/scripts/probes.sh"
family bundle         "$SKILLS/react-bundle/scripts/probes.sh"
family hook           "$SKILLS/react-hook/scripts/probes.sh"
family form           "$SKILLS/react-form/scripts/probes.sh"
if [ "$has_tanstack" -eq 1 ]; then
  family tanstack     "$SKILLS/tanstack-review/scripts/probes.sh"
else
  echo "skipped: tanstack-review (no @tanstack/ in the scope)"
fi

severity_of() { awk -F'|' -v id="$1" '{ k = $2; gsub(/[ `]/, "", k) } k == id { s = $5; gsub(/ /, "", s); print s; exit }' <<<"$MAP_ROWS"; }
MAP_ROWS="$(grep -E '^\| `' "$MAP")"

sort -u "$TMP/hits" >"$TMP/hits.u"
: >"$TMP/graded"
while IFS=$'\t' read -r id path ln label; do
  sev="$(severity_of "$id")"
  [ -n "$sev" ] || sev="unmapped"
  printf '%s\t%s\t%s\t%s\t%s\n' "$sev" "$id" "$path" "$ln" "$label" >>"$TMP/graded"
done <"$TMP/hits.u"

for sev in blocking high medium low unmapped; do
  n="$(awk -F'\t' -v s="$sev" '$1 == s' "$TMP/graded" | wc -l)"
  printf '\n== %s (%s lead(s))\n' "$sev" "$n"
  awk -F'\t' -v s="$sev" '$1 == s { printf "   %-18s %s:%s  [%s]\n", $2, $3, $4, $5 }' "$TMP/graded"
done
printf '\n== Done. Every line is a lead: read the passage, check the precedence tables, then report.\n'
