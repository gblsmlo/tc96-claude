#!/usr/bin/env bash
# react-form probes. Usage: bash probes.sh [target]  (default: src, or . without src)
# Each hit prints file:line and the ID to cite. A probe points; it is not a finding.
# Multi-line probes print the line where the match starts. Needs rg; without it nothing is probed.
set -uo pipefail

TARGET="${1:-}"
if [ -z "$TARGET" ]; then [ -d src ] && TARGET=src || TARGET=.; fi
GLOBS=(-g '*.{ts,tsx,js,jsx}' -g '!node_modules' -g '!dist')
hits=0
SEEN="$(mktemp)"
trap 'rm -f "$SEEN"' EXIT

if ! command -v rg >/dev/null 2>&1; then
  echo "rg not found: no probe ran in $TARGET"
  exit 0
fi

search() { rg -n --no-heading "${GLOBS[@]}" "$@" "$TARGET" 2>/dev/null; }
search_multi() { rg -n --no-heading -U -o "${GLOBS[@]}" "$@" "$TARGET" 2>/dev/null; }

emit() {
  local l key
  while IFS= read -r l; do
    key="$(cut -d: -f1,2 <<<"$l")  $1"
    grep -qxF -- "$key" "$SEEN" && continue
    echo "$key" >> "$SEEN"
    printf '%s  %s\n' "$key" "$2"
    hits=$((hits + 1))
  done
}

first_lines() { grep -E "$1"; }

emit REACT-FRM-02 "await before the form's data is read (new FormData); read it first" < <(
  search_multi -e 'await [^\n]*\n(?:[^\n]*\n){0,8}?[^\n]*new FormData\(' | first_lines ':[0-9]+:await ')

emit REACT-FRM-02 "event.currentTarget after an await; it is null by then" < <(
  search_multi -e 'await [^\n]*\n(?:[^\n]*\n){0,8}?[^\n]*\.currentTarget' | first_lines ':[0-9]+:await ')

emit REACT-ASYNC-09 "throw inside onSubmit/action/handleSubmit; an expected error is state (RHF: RHF-ERR-03)" < <(
  search_multi -e '(onSubmit|handleSubmit|action)\b[^\n]*\n(?:[^\n]*\n){0,12}?[^\n]*\bthrow\s+(new\s+)?\w*' | first_lines ':[0-9]+:(onSubmit|handleSubmit|action)')

no_validation() {
  local f
  while IFS= read -r f; do
    rg -q 'resolver|required|validate|pattern:|minLength|maxLength|useFieldArray|useWatch|\bwatch\(' "$f" && continue
    rg -n -m 1 'useForm\(' "$f" | sed "s|^|$f:|" | awk -F: '{ print $1 ":" $2 }'
  done < <(rg -l "${GLOBS[@]}" 'useForm\(' "$TARGET" 2>/dev/null)
}
emit "triage(note-2)" "useForm( with no validation, array or dependent field (heuristic); a native form may be enough" < <(no_validation)

controlled_reset() {
  local f
  while IFS= read -r f; do
    rg -q 'value=\{' "$f" || continue
    rg -n '(currentTarget|formRef|form|ref\.current)\??\.reset\(\)' "$f" | awk -F: -v f="$f" '{ print f ":" $1 }'
  done < <(rg -l "${GLOBS[@]}" '(currentTarget|formRef|form|ref\.current)\??\.reset\(\)' "$TARGET" 2>/dev/null)
}
emit REACT-FRM-04 "DOM .reset() in a file with controlled inputs (value=); controlled fields reset their own state" < <(controlled_reset)

if [ "$hits" -eq 0 ]; then echo "no hits in $TARGET"; else echo "$hits candidate(s); read each before reporting"; fi

if rg -q "${GLOBS[@]}" 'useForm\(' "$TARGET" 2>/dev/null; then
  echo
  echo "useForm( found: running the React Hook Form probes (rhf-probes.sh)"
  bash "$(dirname "${BASH_SOURCE[0]}")/rhf-probes.sh" "$TARGET"
fi
exit 0
