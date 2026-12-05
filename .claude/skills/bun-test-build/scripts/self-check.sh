#!/usr/bin/env bash
# Self-check of the test you just wrote under `bun test`. Usage: bash self-check.sh <file>
# Every item below is a failure that stays GREEN if it slips through.
set -uo pipefail

ALVO="${1:-}"
[ -z "$ALVO" ] && { echo "usage: bash self-check.sh <test-file>" >&2; exit 1; }
n=0
check() { n=$((n+1)); saida="$(rg -n --no-messages "$4" "$ALVO" 2>/dev/null)"
  if [ -n "$saida" ]; then printf '\033[1m%2d. ✗ %s\033[0m  (%s)\n' "$n" "$2" "$3"; echo "$saida" | sed 's|^|      |'
  else printf '%2d. ✓ %s\n' "$n" "$2"; fi; }

echo "bun test self-check — $ALVO"
case "$ALVO" in
  *.test.ts|*.test.tsx|*.test.js|*_test.ts|*.spec.ts|*.spec.tsx|*_spec.ts) echo " 0. ✓ the name matches the discovery pattern (BUN-TEST-01)";;
  *) printf '\033[1m 0. ✗ NAME OUTSIDE THE DISCOVERY PATTERN\033[0m  (BUN-TEST-01) — the file never runs, and nothing warns\n';;
esac
check 1 "assertion in catch/callback/if with expect.assertions" BUN-TEST-06 'catch\s*\(|\.then\(|forEach\('
check 2 "no done — async means async/await"                    BUN-TEST-17 '\bdone\b\s*\)|\(done\)'
check 3 "no committed .only"                                   BUN-TEST-08 '\.only\('
check 4 "a known bug goes in test.failing, not .skip"          BUN-TEST-11 '\.skip\('
check 5 "no fixed delay waiting on a render, effect or hook"   BUN-TEST-32 'Bun\.sleep|new Promise\(\s*\(?\w*\)?\s*=>\s*setTimeout'
check 6 ".toThrow with a class or a message"                   "—"         'toThrow\(\s*\)'
check 7 "useFakeTimers not used to freeze a date"              BUN-TEST-20 'useFakeTimers[^)]*\)[\s\S]{0,120}new Date'
check 8 "a formatted date with a fixed time zone"              BUN-TEST-21 'toLocaleDateString|toLocaleString|Intl\.DateTimeFormat'
check 9 "component: cleanup() present"                         BUN-TEST-26 'render\('
check 10 "every userEvent awaited"                             "—"         '[^t] userEvent\.'
check 11 "a wait targets the ready state, not mere presence"   BUN-TEST-30 '(waitFor|waitUntil)\(\s*\(\)\s*=>.*(\.length\s*>\s*0|!==?\s*null|toBeTruthy\(\)|toBeDefined\(\))'
check 12 "an absence assertion first proves the entry exists"  BUN-TEST-33 'not\.toContain\('

# Project-level: the jest-dom type augmentation, if any. `void` as the second argument is
# load-bearing — with `T`, tsc fails with TS2320 on toBeEmpty (Bun - Tests - DOM and Components, 2a).
aug="$(grep -rlE 'TestingLibraryMatchers' --include='*.d.ts' --include='*.ts' . 2>/dev/null | grep -v node_modules)"
if [ -n "$aug" ]; then
  bad="$(grep -nE 'TestingLibraryMatchers<[^>]*,[[:space:]]*T[[:space:]]*>' $aug 2>/dev/null)"
  if [ -n "$bad" ]; then printf '\033[1m13. ✗ jest-dom augmentation uses T, not void\033[0m  (DOM doc 2a — TS2320 on toBeEmpty)\n'; echo "$bad" | sed 's|^|      |'
  else echo "13. ✓ jest-dom type augmentation keeps void as the second argument"; fi
fi

cat <<'FIM'

Items 1, 5, 8, 9, 10, 11 and 12 are heuristic: the probe points at the file, you confirm by reading.
  1  there is a catch/callback -> check whether expect.assertions(n) exists
  8  there is a formatted date -> check whether TZ is pinned
  9  there is a render()       -> check for cleanup() in afterEach (or in the preload)
 10  there is a userEvent      -> check that ALL of them are awaited
  5  there is a fixed delay    -> keep it only if the delay is the subject of the test, with a comment saying why
 11  a wait checks presence    -> would the loading render satisfy it? Wait for what only the ready state shows
 12  there is a not.toContain  -> if the collection is filled after the call (a log, an event), wait for the entry first

The three that require running, not reading:
  bun test <file>        # it passes in isolation
  bun test --randomize   # the suite still passes in random order (BUN-TEST-09)
  tsc --noEmit           # the runner does not check types (BUN-TEST-18)

Actually run all three. "It should pass" is not verification.
FIM
