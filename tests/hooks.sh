#!/usr/bin/env bash
# Proves the three type-check layers of TOOL-12 on a Bun workspace built in a temporary
# directory: the file layer (hooks/bun-format.sh), the scope layer (hooks/bun-verify.sh) and
# the project layer (`bun check` at the root, as CI runs it).
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOKS="$REPO_DIR/plugins/tc96/hooks"
PASSED=0; FAILED=0; SKIPPED=0
started=$(date +%s)

ok()   { printf 'ok       hooks: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad()  { printf 'fail     hooks: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
skip() { printf 'skip     hooks: %s\n' "$1"; SKIPPED=$((SKIPPED + 1)); }
report() {
  printf 'hooks: %d passed, %d failed, %d skipped in %ds\n' "$PASSED" "$FAILED" "$SKIPPED" "$(( $(date +%s) - started ))"
  [ "$FAILED" -eq 0 ]
}

if ! command -v bun >/dev/null 2>&1 || ! grep -q '^Usage: bun check' <<<"$(bun check --help 2>&1)"; then
  skip "bun with a native 'bun check' not found, the type-check layers are not proved"
  report; exit $?
fi

FIX="$(mktemp -d)"
if [ -n "${HOOKS_TEST_KEEP:-}" ]; then printf 'keep     hooks: fixture in %s\n' "$FIX"; else trap 'rm -rf "$FIX"' EXIT; fi
export TMPDIR="$FIX/tmp"; mkdir -p "$TMPDIR"
export TC96_CHECK_LOCK="$FIX/machine.lock" TC96_CHECK_FREE_MB=0
# Set when the recorder runs this file: the runs below would take themselves for part of that check.
unset TC96_CHECK_HELD
P="$FIX/project"

write() { mkdir -p "$(dirname "$P/$1")"; printf '%s\n' "$2" > "$P/$1"; }
tsconfig='{ "compilerOptions": { "strict": true, "noEmit": true, "module": "esnext", "moduleResolution": "bundler", "target": "esnext", "lib": ["ESNext"], "skipLibCheck": true }, "exclude": ["node_modules", "**/*.test.ts"] }'

write .gitignore 'node_modules/'
write package.json '{ "name": "fixture", "private": true, "workspaces": ["packages/*"], "scripts": { "typecheck": "bun check" } }'
write tsconfig.json "$tsconfig"
write packages/a/package.json '{ "name": "a", "version": "0.0.0", "main": "src/index.ts", "scripts": { "typecheck": "bun check" } }'
write packages/a/tsconfig.json "$tsconfig"
write packages/a/src/index.ts 'export const n: number = 1;'
write packages/b/package.json '{ "name": "b", "version": "0.0.0", "main": "src/index.ts", "scripts": { "typecheck": "bun check" }, "dependencies": { "a": "workspace:*" } }'
write packages/b/tsconfig.json "$tsconfig"
write packages/b/src/index.ts 'import { n } from "a";
export const s: number = n;'
# A runtime test with no type import, so the type checks need no @types/bun.
write packages/b/src/b.test.ts 'const { test, expect } = await import("bun:test");
const { s } = await import("./index.ts");
test("s mirrors a", () => expect(s).toBe(1));'
write packages/c/package.json '{ "name": "c", "version": "0.0.0", "scripts": { "typecheck": "bun check" } }'
write packages/c/tsconfig.json "$tsconfig"
write packages/c/src/broken.ts 'export const wrong: string = 1 as unknown as number;'
write packages/c/src/index.ts 'import { wrong } from "./broken";
export const w: string = wrong;'
# e declares b, not a: an indirect dependent of a. Its error shows whenever it is in scope.
write packages/e/package.json '{ "name": "e", "version": "0.0.0", "scripts": { "typecheck": "bun check" }, "dependencies": { "b": "workspace:*" } }'
write packages/e/tsconfig.json "$tsconfig"
write packages/e/src/index.ts 'import { s } from "b";
export const wrong: string = s;'
write packages/d/package.json '{ "name": "d", "version": "0.0.0", "scripts": { "typecheck": "tsc --noEmit" } }'
write packages/d/tsconfig.json "$tsconfig"
write packages/d/src/index.ts 'export const ok = 1;'

(cd "$P" && bun install >/dev/null 2>&1) || { bad "fixture: bun install failed"; report; exit 1; }
(cd "$P" && git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -qm init) ||
  { bad "fixture: git init failed"; report; exit 1; }

edit_hook() {  # session, file
  jq -n --arg s "$1" --arg f "$P/$2" '{session_id: $s, tool_name: "Edit", tool_input: {file_path: $f}}' |
    bash "$HOOKS/bun-format.sh"
}
stop_hook() {  # session
  jq -n --arg s "$1" --arg c "$P" '{session_id: $s, cwd: $c, stop_hook_active: false}' |
    bash "$HOOKS/bun-verify.sh"
}
reason() { jq -r '.reason // empty' <<<"$1" 2>/dev/null; }

# File layer (TOOL-12): the edited file's own type errors reach Claude, with the rule.
write packages/b/src/index.ts 'import { n } from "a";
export const s: number = n;
export const bad: string = 2;'
out=$(edit_hook s1 packages/b/src/index.ts)
r=$(reason "$out")
if [[ "$r" == *"TOOL-12"* && "$r" == *"TS2322"* && "$r" == *"index.ts(3,"* ]]; then ok "file layer reports the edited file's type error"
else bad "file layer reports the edited file's type error" "$out"; fi

# File layer: an error in an imported file is not the edited file's; the hook stays silent.
out=$(edit_hook s1 packages/c/src/index.ts)
if [ -z "$out" ]; then ok "file layer ignores errors in imported files"
else bad "file layer ignores errors in imported files" "$out"; fi

# File layer: a package whose typecheck script is not bun check gets no file-layer check.
write packages/d/src/index.ts 'export const ok: string = 1;'
out=$(edit_hook s1 packages/d/src/index.ts)
if [ -z "$out" ]; then ok "file layer is silent when typecheck is not bun check"
else bad "file layer is silent when typecheck is not bun check" "$out"; fi
write packages/d/src/index.ts 'export const ok = 1;'

# File layer: a clean edit is silent (TOOL-10).
write packages/b/src/index.ts 'import { n } from "a";
export const s: number = n;'
out=$(edit_hook s1 packages/b/src/index.ts)
if [ -z "$out" ]; then ok "file layer is silent on a clean file"
else bad "file layer is silent on a clean file" "$out"; fi

# Scope layer: a session that edited no code or config file never runs it.
write packages/a/src/index.ts 'export const n: string = "x";'
out=$(stop_hook s0)
if [ -z "$out" ]; then ok "scope layer skips a session with no code or config edit"
else bad "scope layer skips a session with no code or config edit" "$out"; fi

# Scope layer (TOOL-12): a's export changed type; b, which declares a, breaks and is reported
# with the command to rerun. c's old error is outside the scope and stays out of the report.
edit_hook s2 packages/a/src/index.ts >/dev/null
out=$(stop_hook s2)
r=$(reason "$out")
if [[ "$r" == *"TOOL-12"* && "$r" == *'$ (cd packages/b && bun run typecheck)'* && "$r" == *"TS2322"* && "$r" != *"packages/c"* ]]; then
  ok "scope layer checks the declared dependents of a changed package"
else bad "scope layer checks the declared dependents of a changed package" "$out"; fi

# Scope layer (TEST-08): the types are fixed but the value changed; b's own test fails.
write packages/a/src/index.ts 'export const n: number = 2;'
out=$(stop_hook s2)
r=$(reason "$out")
if [[ "$r" == *"TEST-08"* && "$r" != *"TOOL-12"* && "$r" == *'$ (cd packages/b && bun test)'* ]]; then
  ok "scope layer runs the tests of the dependents"
else bad "scope layer runs the tests of the dependents" "$out"; fi

# Scope layer: passing is silent (TOOL-10), and unchanged code is not checked twice.
write packages/a/src/index.ts 'export const n: number = 1;
export const unit = "count";'
out=$(stop_hook s2)
if [ -z "$out" ]; then ok "scope layer is silent when the scope passes"
else bad "scope layer is silent when the scope passes" "$out"; fi
BUN_VERIFY_LOG="$FIX/verify.log" stop_hook s2 >/dev/null
if grep -q 'skip: unchanged since last pass' "$FIX/verify.log" 2>/dev/null; then ok "scope layer does not check unchanged code twice"
else bad "scope layer does not check unchanged code twice" "$(cat "$FIX/verify.log" 2>/dev/null)"; fi

# Scope layer: code changed after a pass is checked again, an .mts file included.
write packages/b/src/extra.mts 'export const e: number = "x";'
out=$(stop_hook s2)
r=$(reason "$out")
if [[ "$r" == *'$ (cd packages/b && bun run typecheck)'* && "$r" == *"extra.mts"* ]]; then ok "scope layer checks again once the code changed"
else bad "scope layer checks again once the code changed" "$out"; fi
rm -f "$P/packages/b/src/extra.mts"
stop_hook s2 >/dev/null

# Scope layer (TEST-08): an indirect dependent and a root config change stay out of the scope,
# and the log names the config left to CI.
write tsconfig.json '{ "compilerOptions": { "strict": true, "noEmit": true, "module": "esnext", "moduleResolution": "bundler", "target": "esnext", "lib": ["ESNext"], "skipLibCheck": true, "noImplicitReturns": true }, "exclude": ["node_modules", "**/*.test.ts"] }'
edit_hook s2 tsconfig.json >/dev/null
out=$(BUN_VERIFY_LOG="$FIX/config.log" stop_hook s2)
if [ -z "$out" ] && grep -q 'scope=packages/a packages/b left_to_ci=tsconfig.json ' "$FIX/config.log" 2>/dev/null; then
  ok "scope layer leaves indirect dependents and a root config change to CI"
else bad "scope layer leaves indirect dependents and a root config change to CI" "$out"$'\n'"$(cat "$FIX/config.log" 2>/dev/null)"; fi

# Scope layer: a block names the files left to CI too.
write packages/a/src/index.ts 'export const n: string = "x";'
r=$(reason "$(stop_hook s2)")
if [[ "$r" == *"scope: packages/a packages/b; left to CI: tsconfig.json)"* && "$r" != *"packages/c"* && "$r" != *"packages/e"* ]]; then
  ok "scope layer names in its report the files left to CI"
else bad "scope layer names in its report the files left to CI" "$r"; fi
write tsconfig.json "$tsconfig"

# Scope layer: a root file that is not config (a README) is not named.
write README.md '# fixture'
write packages/a/src/index.ts 'export const n: number = 1;
export const unit = "items";'
BUN_VERIFY_LOG="$FIX/readme.log" stop_hook s2 >/dev/null
if grep -q 'scope=packages/a packages/b left_to_ci= ' "$FIX/readme.log" 2>/dev/null; then ok "scope layer does not name a root file that is not config"
else bad "scope layer does not name a root file that is not config" "$(cat "$FIX/readme.log" 2>/dev/null)"; fi

# Scope layer: without origin/HEAD, work committed during the session stays in scope, and a
# session whose folder is a package still checks from the repository root.
edit_hook s6 packages/a/src/index.ts >/dev/null
write packages/a/src/index.ts 'export const n: string = "x";'
(cd "$P" && git add -A && git -c user.name=t -c user.email=t@t commit -qm "break a")
r=$(reason "$(stop_hook s6)")
if [[ "$r" == *'$ (cd packages/b && bun run typecheck)'* ]]; then ok "scope layer keeps commits made during the session"
else bad "scope layer keeps commits made during the session" "$r"; fi
r=$(reason "$(jq -n --arg c "$P/packages/b" '{session_id: "s6", cwd: $c, stop_hook_active: false}' | bash "$HOOKS/bun-verify.sh")")
if [[ "$r" == *"scope: packages/a packages/b"* ]]; then ok "scope layer checks from the repository root"
else bad "scope layer checks from the repository root" "$r"; fi

# Scope layer (TEST-08): a root config change alone checks no package.
write bunfig.toml '[install]'
edit_hook s7 bunfig.toml >/dev/null
out=$(BUN_VERIFY_LOG="$FIX/alone.log" stop_hook s7)
if [ -z "$out" ] && grep -q 'skip: no workspace package changed; left to CI: bunfig.toml$' "$FIX/alone.log" 2>/dev/null; then
  ok "scope layer checks no package for a root config change alone"
else bad "scope layer checks no package for a root config change alone" "$out"$'\n'"$(cat "$FIX/alone.log" 2>/dev/null)"; fi
rm -f "$P/bunfig.toml"

# Project layer: `bun check` at the root, the command CI runs, finds c's error,
# which the scope of a's change left out.
out=$(cd "$P" && bun check --no-script --no-pretty 2>&1)
if [[ "$out" == *"packages/c/src/broken.ts"* && "$out" == *"TS2322"* ]]; then ok "project layer finds what the scope left out"
else bad "project layer finds what the scope left out" "$out"; fi

# Scope layer with a `test:changed` script (TEST-10): the project's command runs in place of the
# loop over packages. Each package's own scripts fail here, so a run of the loop shows.
D="$FIX/delegated"
mkdir -p "$D/packages/a/src"
printf '%s\n' '{ "name": "delegated", "private": true, "workspaces": ["packages/*"], "scripts": { "test:changed": "sh ./changed.sh" } }' > "$D/package.json"
printf '%s\n' '{ "name": "a", "scripts": { "typecheck": "exit 1", "test": "exit 1" } }' > "$D/packages/a/package.json"
printf '%s\n' 'export const n = 1;' > "$D/packages/a/src/index.ts"
printf '%s\n' '' > "$D/packages/a/src/a.test.ts"
: > "$D/bunfig.toml"
# shellcheck disable=SC2016 # the variables are the script's own
printf '%s\n' 'pwd -P >> "$RUNS"' 'cat "$OUTPUT"' 'exit "$CODE"' > "$D/changed.sh"
(cd "$D" && git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -qm init)
printf '%s\n' 'export const n = 2;' > "$D/packages/a/src/index.ts"
RUNS="$FIX/runs"; : > "$RUNS"
delegated_stop() {  # session, exit code of test:changed, its output
  printf '%s\n' "$3" > "$FIX/output"
  jq -n --arg s "$1" --arg c "$D/packages/a" '{session_id: $s, cwd: $c, stop_hook_active: false}' |
    RUNS="$RUNS" OUTPUT="$FIX/output" CODE="$2" bash "$HOOKS/bun-verify.sh"
}
mark_delegated() { jq -n --arg s "$1" --arg f "$D/packages/a/src/index.ts" '{session_id: $s, tool_name: "Edit", tool_input: {file_path: $f}}' | bash "$HOOKS/bun-format.sh" >/dev/null; }
mark_delegated d1
out=$(delegated_stop d1 0 'left to CI: bun.lock')
if [ -z "$out" ] && [ "$(cat "$RUNS")" = "$(cd "$D" && pwd -P)" ]; then ok "scope layer runs test:changed once, from the root, silent when it passes"
else bad "scope layer runs test:changed once, from the root, silent when it passes" "$out"$'\n'"runs: $(cat "$RUNS")"; fi
delegated_stop d1 0 '' >/dev/null
if [ "$(wc -l < "$RUNS" | tr -d ' ')" = 1 ]; then ok "scope layer does not run test:changed again on unchanged code"
else bad "scope layer does not run test:changed again on unchanged code" "runs: $(cat "$RUNS")"; fi

# A failure blocks with the command to rerun, both rules, and the first and last diagnostics of a
# long output, in about 60 lines (TOOL-10).
mark_delegated d2
printf '%s\n' 'export const n = 3;' > "$D/packages/a/src/index.ts"
noise() { local i=0; while [ "$i" -lt 100 ]; do i=$((i + 1)); echo "a:test | (pass) handles an error $1$i"; done; }
r=$(reason "$(delegated_stop d2 1 "$(noise x)"$'\n''a:test | (fail) adds two numbers'$'\n'"$(noise y)"$'\n''Tasks: 1 failed')")
if [[ "$r" == *'$ bun run test:changed'* && "$r" == *"TOOL-12"* && "$r" == *"TEST-08"* && "$r" != *"cd packages"* ]]; then
  ok "scope layer blocks when test:changed fails, with the command to rerun"
else bad "scope layer blocks when test:changed fails, with the command to rerun" "$r"; fi
if [[ "$r" == *"(fail) adds two numbers"* && "$r" == *"Tasks: 1 failed"* && "$r" != *"error x50"* && "$(wc -l <<<"$r")" -le 70 ]]; then
  ok "scope layer keeps the failures of a long test:changed output"
else bad "scope layer keeps the failures of a long test:changed output" "$(wc -l <<<"$r") lines"$'\n'"$r"; fi
mark_delegated d3
first=$(BUN_VERIFY_MAX_FAILS=1 delegated_stop d3 1 'x'); second=$(BUN_VERIFY_MAX_FAILS=1 delegated_stop d3 1 'x')
if [[ "$first" == *"test:changed"* && -z "$second" ]]; then ok "scope layer stops blocking after MAX_FAILS with test:changed"
else bad "scope layer stops blocking after MAX_FAILS with test:changed" "first: $first"$'\n'"second: $second"; fi
mark_delegated d4
r=$(reason "$(delegated_stop d4 124 'x')")
if [[ "$r" == *"stopped at the limit of 800 s"* ]]; then ok "scope layer says when test:changed ran out of time"
else bad "scope layer says when test:changed ran out of time" "$r"; fi

# A busy machine and the memory limit say nothing about the code: the stop is allowed, and checked again.
mark_delegated d7
printf '%s\n' 'export const n = 7;' > "$D/packages/a/src/index.ts"
(cd "$FIX" && exec python3 -I "$HOOKS/check-record.py" -- sleep 3) >/dev/null 2>&1 &
holder=$!
for _ in $(seq 1 50); do [ -s "$TC96_CHECK_LOCK" ] && break; sleep 0.1; done
: > "$RUNS"
out=$(TC96_CHECK_WAIT=0.5 delegated_stop d7 1 'broken')
if [ ! -s "$RUNS" ] && jq -e '.decision == null and (.systemMessage | contains("not checked") and contains("sleep 3"))' <<<"$out" >/dev/null; then
  ok "scope layer allows the stop, with a message, while another check holds the machine"
else bad "scope layer allows the stop, with a message, while another check holds the machine" "$out"; fi
wait "$holder"
r=$(reason "$(delegated_stop d7 1 'broken')")
if [[ "$r" == *"broken"* ]]; then ok "scope layer checks the same code at the next stop"
else bad "scope layer checks the same code at the next stop" "$r"; fi
mark_delegated d8
out=$(delegated_stop d8 137 'x')
if jq -e '.decision == null and (.systemMessage | contains("not checked"))' <<<"$out" >/dev/null; then ok "scope layer does not block on a run stopped for memory"
else bad "scope layer does not block on a run stopped for memory" "$out"; fi

# A pass of test:changed recorded on the same code is reused (TEST-11): the hook runs nothing.
record() { (cd "$D" && RUNS="$RUNS" OUTPUT="$FIX/output" CODE="${CODE:-0}" python3 -I "$HOOKS/check-record.py" "$@"); }
mark_delegated d5
printf '%s\n' 'export const n = 5;' > "$D/packages/a/src/index.ts"
: > "$FIX/output"; : > "$RUNS"
record -- bun run test:changed >/dev/null
out=$(delegated_stop d5 1 'would fail')
if [ -z "$out" ] && [ "$(wc -l < "$RUNS" | tr -d ' ')" = 1 ]; then ok "scope layer reuses a recorded pass of test:changed on the same code"
else bad "scope layer reuses a recorded pass of test:changed on the same code" "$out"$'\n'"runs: $(cat "$RUNS")"; fi

# An open delivery defers the scope layer; closed, the same code is checked and blocks.
mark_delegated d6
printf '%s\n' 'export const n = 6;' > "$D/packages/a/src/index.ts"
mkdir -p "$D/docs/runs/slug"; : > "$RUNS"
record delivery open slug >/dev/null
out=$(BUN_VERIFY_LOG="$FIX/delivery.log" delegated_stop d6 1 'broken')
if [ -z "$out" ] && [ ! -s "$RUNS" ] && grep -q 'skip: delivery slug in progress' "$FIX/delivery.log" 2>/dev/null; then ok "scope layer waits while a delivery is open"
else bad "scope layer waits while a delivery is open" "$out"$'\n'"$(cat "$FIX/delivery.log" 2>/dev/null)"; fi
record delivery close >/dev/null
r=$(reason "$(delegated_stop d6 1 'broken')")
if [[ "$r" == *'$ bun run test:changed'* && "$r" == *"broken"* ]]; then ok "scope layer checks the code once the delivery is closed"
else bad "scope layer checks the code once the delivery is closed" "$r"; fi

# File layer: with a format and a lint config, the edited file is formatted, safe fixes are
# applied, and what the linter cannot fix reaches Claude (TOOL-02).
L="$FIX/fmtlint"
mkdir -p "$L/src"
printf '[fmt]\n' > "$L/bunfig.toml"
printf '%s\n' '{ "rules": { "eqeqeq": "error" } }' > "$L/.oxlintrc.json"
printf '%s\n' '{ "name": "fmtlint", "private": true }' > "$L/package.json"
printf 'export const   a=1\n' > "$L/src/f.ts"
out=$(jq -n --arg f "$L/src/f.ts" '{session_id: "s8", tool_input: {file_path: $f}}' | bash "$HOOKS/bun-format.sh")
if [ -z "$out" ] && [ "$(cat "$L/src/f.ts")" = "export const a = 1;" ]; then ok "file layer formats the edited file"
else bad "file layer formats the edited file" "$out"$'\n'"$(cat "$L/src/f.ts")"; fi
printf 'export function g(x: number) {\n  if (x == 1) return 1;\n  return 0;\n}\n' > "$L/src/l.ts"
r=$(reason "$(jq -n --arg f "$L/src/l.ts" '{session_id: "s8", tool_input: {file_path: $f}}' | bash "$HOOKS/bun-format.sh")")
if [[ "$r" == *"Rule TOOL-04"* && "$r" == *"eqeqeq"* && "$r" == *'$ bun lint'* ]]; then ok "file layer reports what the linter cannot fix"
else bad "file layer reports what the linter cannot fix" "$r"; fi

# A single-package Bun project: the scope is the root.
S="$FIX/single"
mkdir -p "$S/src"
printf '%s\n' '{ "name": "single", "private": true, "scripts": { "typecheck": "bun check", "test": "bun test" } }' > "$S/package.json"
printf '%s\n' "$tsconfig" > "$S/tsconfig.json"
: > "$S/bunfig.toml"
printf '%s\n' 'export const x: number = "x";' > "$S/src/x.ts"
printf '%s\n' 'const { test, expect } = await import("bun:test");' 'test("fails", () => expect(1).toBe(2));' > "$S/src/x.test.ts"
single_stop() { jq -n --arg s "$1" --arg c "$S" '{session_id: $s, cwd: $c, stop_hook_active: false}' | bash "$HOOKS/bun-verify.sh"; }
mark() { jq -n --arg s "$1" --arg f "$2" '{session_id: $s, tool_name: "Edit", tool_input: {file_path: $f}}' | bash "$HOOKS/bun-format.sh" >/dev/null; }
mark s3 "$S/src/x.ts"
r=$(reason "$(single_stop s3)")
if [[ "$r" == *'$ (cd . && bun run typecheck)'* && "$r" == *"TS2322"* && "$r" == *'$ (cd . && bun run test)'* ]]; then ok "scope layer checks the root of a single package with its scripts"
else bad "scope layer checks the root of a single package with its scripts" "$r"; fi

# Without a typecheck script, the scope layer falls back to bun check.
printf '%s\n' '{ "name": "single", "private": true }' > "$S/package.json"
r=$(reason "$(single_stop s3)")
if [[ "$r" == *'$ (cd . && bun check --no-script --no-pretty)'* ]]; then ok "scope layer falls back to bun check without a typecheck script"
else bad "scope layer falls back to bun check without a typecheck script" "$r"; fi

# A single package with `test:changed` runs it too.
printf '%s\n' '{ "name": "single", "private": true, "scripts": { "test:changed": "echo own command; exit 1", "typecheck": "bun check" } }' > "$S/package.json"
r=$(reason "$(single_stop s3)")
if [[ "$r" == *'$ bun run test:changed'* && "$r" == *"own command"* && "$r" != *"(cd ."* ]]; then ok "scope layer runs test:changed in a single package"
else bad "scope layer runs test:changed in a single package" "$r"; fi
printf '%s\n' '{ "name": "single", "private": true }' > "$S/package.json"

# After MAX_FAILS blocks the stop is allowed, so a failure that cannot be fixed never loops.
mark s4 "$S/src/x.ts"
first=$(BUN_VERIFY_MAX_FAILS=1 single_stop s4); second=$(BUN_VERIFY_MAX_FAILS=1 single_stop s4)
if [ -n "$first" ] && [ -z "$second" ]; then ok "scope layer stops blocking after MAX_FAILS"
else bad "scope layer stops blocking after MAX_FAILS" "first: $first"$'\n'"second: $second"; fi

# Without a writable state, the hook falls back to Claude Code's loop guard.
mark s9 "$S/src/x.ts"
chmod 555 "$TMPDIR/claude-bun-verify"
guarded=$(jq -n --arg c "$S" '{session_id: "s9", cwd: $c, stop_hook_active: true}' | bash "$HOOKS/bun-verify.sh")
unguarded=$(jq -n --arg c "$S" '{session_id: "s9", cwd: $c, stop_hook_active: false}' | bash "$HOOKS/bun-verify.sh")
chmod 755 "$TMPDIR/claude-bun-verify"
if [ -z "$guarded" ] && [ -n "$unguarded" ]; then ok "scope layer uses stop_hook_active without a writable state"
else bad "scope layer uses stop_hook_active without a writable state" "guarded: $guarded"$'\n'"unguarded: $unguarded"; fi

# A project without bun.lock, bun.lockb or bunfig.toml is not a Bun project: silent.
rm -f "$S/bunfig.toml"; : > "$S/package-lock.json"
mark s5 "$S/src/x.ts"
out=$(single_stop s5)
if [ -z "$out" ]; then ok "scope layer is silent outside a Bun project"
else bad "scope layer is silent outside a Bun project" "$out"; fi

report
