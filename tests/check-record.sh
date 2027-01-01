#!/usr/bin/env bash
# Proves hooks/check-record.py (TEST-11) on a git repository built in a temporary directory:
# when a recorded pass is reused, when it is refused, and when a delivery defers the stop hook.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$REPO_DIR/plugins/tc96/hooks/check-record.py"
PASSED=0; FAILED=0
started=$(date +%s)

ok()  { printf 'ok       check-record: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad() { printf 'fail     check-record: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
report() {
  printf 'check-record: %d passed, %d failed in %ds\n' "$PASSED" "$FAILED" "$(( $(date +%s) - started ))"
  [ "$FAILED" -eq 0 ]
}

FIX="$(mktemp -d)"
trap 'rm -rf "$FIX"' EXIT
P="$FIX/project"; RUNS="$FIX/runs"
mkdir -p "$P/src" "$P/pkg"
# The check counts its own runs outside the repository, so a run never changes the code state.
# shellcheck disable=SC2016 # the variables are the script's own
printf '%s\n' 'echo "$*" >> "$RUNS"' 'echo " 3 pass"' 'echo " 0 fail"' 'exit "${CODE:-0}"' > "$P/check.sh"
echo 'export const n = 1;' > "$P/src/a.ts"
(cd "$P" && git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -qm init) || { bad "fixture: git init failed"; report; exit 1; }
export RUNS
# A lock of its own and no wait for memory: a check of another session never delays these tests.
export TC96_CHECK_LOCK="$FIX/machine.lock" TC96_CHECK_FREE_MB=0
# Set when the recorder runs this file: the runs below would take themselves for part of that check.
unset TC96_CHECK_HELD
check() { (cd "$P" && python3 -I "$SCRIPT" "$@"); }
runs() { if [ -f "$RUNS" ]; then wc -l < "$RUNS" | tr -d ' '; else echo 0; fi; }
defers() {  # expected exit of `delivery deferring`, name
  local status; check delivery deferring >/dev/null; status=$?
  if [ "$status" = "$1" ]; then ok "$2"; else bad "$2" "$(check delivery deferring)"; fi
}
expect_runs() {  # count, name, output
  if [ "$(runs)" = "$1" ]; then ok "$2"; else bad "$2" "runs: $(runs), expected $1"$'\n'"${3:-}"; fi
}

out=$(check -- sh check.sh all); status=$?
if [ "$status" = 0 ] && [[ "$out" == *"ran \`sh check.sh all\`"* && "$out" == *"exit 0"* ]]; then ok "a first run is recorded"
else bad "a first run is recorded" "$out"; fi
record=$(sed -n 's/^  record: //p' <<<"$out")
if jq -e '.command == "sh check.sh all" and .cwd == "." and .exit == 0 and .stable and (.state | length) == 40
    and (.counts | index("3 pass")) != null and (.output | length) > 0 and (.seconds >= 0) and (.at | length) == 20' "$record" >/dev/null 2>&1; then
  ok "a record holds command, folder, code state, exit code, time, counts and output path"
else bad "a record holds command, folder, code state, exit code, time, counts and output path" "$(cat "$record" 2>&1)"; fi

out=$(check -- sh check.sh all); status=$?
if [ "$status" = 0 ] && [[ "$out" == *"reused the pass"* && "$out" == *"3 pass"* ]]; then expect_runs 1 "the same command on the same code is reused, not run" "$out"
else bad "the same command on the same code is reused, not run" "$out"; fi

echo '// one line' >> "$P/src/a.ts"
out=$(check -- sh check.sh all)
expect_runs 2 "a record is refused after a one-line change of an uncommitted file" "$out"
(cd "$P" && git add -A && git -c user.name=t -c user.email=t@t commit -qm change)
check -- sh check.sh all >/dev/null
expect_runs 2 "committing the same content keeps the record"

echo 'new' > "$P/src/untracked.ts"
check -- sh check.sh all >/dev/null
expect_runs 3 "a record is refused after a new untracked file"

mkdir -p "$P/docs/runs/slug"; echo 'log' > "$P/docs/runs/slug/run.md"
check -- sh check.sh all >/dev/null
expect_runs 3 "the run log of a delivery is not part of the code state"

out=$(CODE=1 check -- sh check.sh failing); status=$?
if [ "$status" = 1 ]; then ok "a failing run returns the command's exit code"; else bad "a failing run returns the command's exit code" "$out"; fi
before=$(runs)
CODE=1 check -- sh check.sh failing >/dev/null
expect_runs $((before + 1)) "a record is refused after a failing run"

before=$(runs)
check -- sh check.sh src >/dev/null
check -- sh check.sh >/dev/null
expect_runs $((before + 2)) "a record of a narrower command is refused for a wider one"
(cd "$P/pkg" && python3 -I "$SCRIPT" -- sh ../check.sh all >/dev/null)
expect_runs $((before + 3)) "a record of another folder is refused"

before=$(runs)
check --fresh -- sh check.sh all >/dev/null
expect_runs $((before + 1)) "--fresh runs even with a valid record"

check -- sh -c 'echo x >> src/generated.ts' >/dev/null
out=$(check -- sh -c 'echo x >> src/generated.ts')
if [[ "$out" == *"the code changed while the command ran"* && "$out" != *"reused the pass"* ]]; then ok "a command that changes files is never reused"
else bad "a command that changes files is never reused" "$out"; fi

before=$(runs)
out=$(check -- sh check.sh first :: sh check.sh second); check -- sh check.sh first :: sh check.sh second >/dev/null
if [[ "$out" == *"sh check.sh first && sh check.sh second"* ]]; then expect_runs $((before + 2)) "commands joined by :: are one check, reused as one" "$out"
else bad "commands joined by :: are one check, reused as one" "$out"; fi
before=$(runs)
out=$(check -- sh -c 'exit 7' :: sh check.sh never); status=$?
if [ "$status" = 7 ]; then expect_runs "$before" "a chain stops at its first failure" "$out"; else bad "a chain stops at its first failure" "status $status"; fi

out=$(check --timeout 1 -- sleep 20); status=$?
if [ "$status" = 124 ] && [[ "$out" == *"stopped at the limit"* ]]; then ok "a run past its limit ends with 124"
else bad "a run past its limit ends with 124" "status $status"$'\n'"$out"; fi

# The limit stops the whole tree: a child that keeps the output open, and one that ignores SIGTERM.
since=$(date +%s)
out=$(check --timeout 1 -- sh -c 'sleep 31 & wait'); status=$?
took=$(( $(date +%s) - since ))
if [ "$status" = 124 ] && [ "$took" -lt 8 ] && ! pgrep -f '^sleep 31$' >/dev/null; then ok "the limit stops the children of the command too"
else bad "the limit stops the children of the command too" "status $status after ${took}s"$'\n'"$out"; fi
pkill -f '^sleep 31$'
since=$(date +%s)
out=$(check --timeout 1 -- sh -c 'trap "" TERM; sleep 32 & wait'); status=$?
took=$(( $(date +%s) - since ))
if [ "$status" = 124 ] && [ "$took" -lt 8 ] && ! pgrep -f '^sleep 32$' >/dev/null; then ok "the limit stops a command that ignores SIGTERM"
else bad "the limit stops a command that ignores SIGTERM" "status $status after ${took}s"$'\n'"$out"; fi
pkill -f '^sleep 32$'

(cd "$P" && exec python3 -I "$SCRIPT" -- sh -c 'sleep 33 & wait') >/dev/null 2>&1 &
recorder=$!
for _ in $(seq 1 50); do pgrep -f '^sleep 33$' >/dev/null && break; sleep 0.1; done
kill -TERM "$recorder"; wait "$recorder"; status=$?
if [ "$status" = 143 ] && ! pgrep -f '^sleep 33$' >/dev/null; then ok "a stopped recorder takes its command with it"
else bad "a stopped recorder takes its command with it" "status $status"; fi
pkill -f '^sleep 33$'

# One check at a time on the machine, whatever the repository.
check -- sh check.sh kept >/dev/null
Q="$FIX/other"; mkdir -p "$Q"; (cd "$Q" && git init -q)
# shellcheck disable=SC2016 # the inner sh expands $0
(cd "$Q" && exec python3 -I "$SCRIPT" -- sh -c 'sleep 3; echo "first $(date +%s%N)" >> "$0"' "$FIX/order") >/dev/null 2>&1 &
holder=$!
for _ in $(seq 1 50); do [ -s "$TC96_CHECK_LOCK" ] && break; sleep 0.1; done
before=$(runs)
out=$(TC96_CHECK_WAIT=0.5 check -- sh check.sh busy); status=$?
if [ "$status" = 75 ] && [[ "$out" == *"did not run"* && "$out" == *"sleep 3"* && "$out" == *"$Q"* ]]; then expect_runs "$before" "a check that waited too long does not run, and names what holds the machine" "$out"
else bad "a check that waited too long does not run, and names what holds the machine" "status $status"$'\n'"$out"; fi
out=$(TC96_CHECK_WAIT=0.5 check -- sh check.sh kept); status=$?
if [ "$status" = 0 ] && [[ "$out" == *"reused the pass"* ]]; then ok "a recorded pass is reused with no wait"
else bad "a recorded pass is reused with no wait" "status $status"$'\n'"$out"; fi
wait "$holder"
# shellcheck disable=SC2016 # the inner sh expands $0
(cd "$Q" && exec python3 -I "$SCRIPT" -- sh -c 'sleep 1; echo first >> "$0"' "$FIX/order2") >/dev/null 2>&1 &
holder=$!
for _ in $(seq 1 50); do [ -s "$TC96_CHECK_LOCK" ] && break; sleep 0.1; done
# shellcheck disable=SC2016 # the inner sh expands $0
check -- sh -c 'echo second >> "$0"' "$FIX/order2" >/dev/null
wait "$holder"
if [ "$(paste -sd ' ' "$FIX/order2")" = "first second" ]; then ok "checks of two repositories run one after the other"
else bad "checks of two repositories run one after the other" "$(cat "$FIX/order2")"; fi
out=$(check -- python3 -I "$SCRIPT" --fresh -- sh check.sh nested); status=$?
if [ "$status" = 0 ]; then ok "a check started by a check does not wait for itself"
else bad "a check started by a check does not wait for itself" "status $status"$'\n'"$out"; fi

eat='x = bytearray(400 * 1024 * 1024); print("survived")'
if systemd-run --user --scope -q --collect -p MemoryMax=64M -- true 2>/dev/null; then
  out=$(TC96_CHECK_MEMORY_MB=150 check -- python3 -c "$eat"); status=$?
  if [ "$status" = 137 ] && [[ "$out" == *"memory limit of 150 MB"* ]] && ! grep -qx survived <<<"$out"; then ok "a command past the memory limit is stopped, and the report says so"
  else bad "a command past the memory limit is stopped, and the report says so" "status $status"$'\n'"$out"; fi
  # shellcheck disable=SC2016 # the inner sh expands $0
  out=$(TC96_CHECK_MEMORY_MB=150 check -- sh -c 'python3 -c "$0"; exit 1' "$eat"); status=$?
  if [ "$status" = 137 ] && [[ "$out" == *"memory limit of 150 MB"* ]]; then ok "a child past the memory limit is reported as such, whatever its parent answers"
  else bad "a child past the memory limit is reported as such, whatever its parent answers" "status $status"$'\n'"$out"; fi
  # shellcheck disable=SC2016 # the inner sh expands $0
  out=$(TC96_CHECK_MEMORY_MB=1000 check -- sh -c 'python3 -c "import time; $0; time.sleep(1.5)"; exit 6' "$eat"); status=$?
  record=$(sed -n 's/^  record: //p' <<<"$out")
  if [ "$status" = 6 ] && jq -e '.peak_mb >= 380 and .peak_mb < 600' "$record" >/dev/null; then ok "under the limit the exit code is the command's, and the record holds the peak"
  else bad "under the limit the exit code is the command's, and the record holds the peak" "status $status"$'\n'"$out"$'\n'"$(cat "$record")"; fi
else
  printf 'skip     check-record: no systemd user scope, the memory limit is not tested\n'
fi
out=$(TC96_CHECK_FREE_MB=99999999 TC96_CHECK_WAIT=1 check --fresh -- sh check.sh low); status=$?
if [ "$status" = 0 ] && [[ "$out" == *"MB free"* ]]; then ok "a check waits for free memory, then runs under its limit"
else bad "a check waits for free memory, then runs under its limit" "status $status"$'\n'"$out"; fi

if [[ "$(cd "$P" && git status --short)" != *tc96-checks* ]]; then ok "records stay out of the working tree"
else bad "records stay out of the working tree" "$(cd "$P" && git status --short)"; fi

N="$FIX/not-a-repo"; mkdir -p "$N"
out=$(cd "$N" && python3 -I "$SCRIPT" -- sh -c 'exit 4' 2>&1); status=$?
if [ "$status" = 4 ] && [[ "$out" == *"not recorded"* ]]; then ok "outside a git repository the command runs and nothing is recorded"
else bad "outside a git repository the command runs and nothing is recorded" "status $status"$'\n'"$out"; fi

# Delivery: the stop hook defers its checks only while a delivery is open and not pushed.
defers 1 "no delivery, nothing deferred"
check delivery open slug >/dev/null
defers 0 "an open delivery defers"
out=$(check measures)
if [[ "$out" == *"| Delivery | slug"* && "$out" == *"| Check runs | 0 ran, 0 reused |"* ]]; then ok "measures count from the opening of the delivery"
else bad "measures count from the opening of the delivery" "$out"; fi
check -- sh check.sh all >/dev/null; check -- sh check.sh all >/dev/null
out=$(check measures)
if [[ "$out" == *"| Check runs | 1 ran, 1 reused |"* && "$out" == *"| \`sh check.sh all\` | . | 1 | 1 |"* ]]; then ok "measures count runs and reuses per command"
else bad "measures count runs and reuses per command" "$out"; fi

git init -q --bare "$FIX/remote.git"
(cd "$P" && git add -A && git -c user.name=t -c user.email=t@t commit -qm more && git remote add origin "$FIX/remote.git" && git push -q -u origin HEAD 2>/dev/null)
out=$(check delivery deferring); status=$?
if [ "$status" = 1 ] && [[ "$out" == *"pushed"* ]]; then ok "a pushed delivery no longer defers"
else bad "a pushed delivery no longer defers" "$out"; fi
echo '// after push' >> "$P/src/a.ts"
(cd "$P" && git -c user.name=t -c user.email=t@t commit -qam later)
defers 0 "a commit after the push defers again"
(cd "$P" && git switch -q -c other)
defers 1 "a delivery defers only on its own branch"
(cd "$P" && git switch -q -)
export TC96_CHECK_DELIVERY_TTL=0
defers 1 "a delivery with no check for longer than the limit stops deferring"
unset TC96_CHECK_DELIVERY_TTL
out=$(check delivery close)
check delivery deferring >/dev/null; status=$?
if [ "$status" = 1 ] && [[ "$out" == *"| Check runs |"* ]]; then ok "closing a delivery prints its measures and ends the deferral"
else bad "closing a delivery prints its measures and ends the deferral" "$out"; fi

report
