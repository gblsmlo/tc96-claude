#!/usr/bin/env bash
# Proves scripts/signals.sh of the skill test-audit on a repository in a temporary folder with planted
# signals: fixes in the history, tests of each size, a skipped and a silent test, and a soft CI step.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SIGNALS="$REPO_DIR/plugins/tc96/skills/test-audit/scripts/signals.sh"
PASSED=0; FAILED=0

ok()  { printf 'ok       test-audit: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad() { printf 'fail     test-audit: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -60 | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
has()   { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "$2" ;; esac; }
lacks() { case "$2" in *"$3"*) bad "$1" "$2" ;; *) ok "$1" ;; esac; }

FIX="$(mktemp -d)"
trap 'rm -rf "$FIX"' EXIT
P="$FIX/project"
mkdir -p "$P/src" "$P/test" "$P/e2e" "$P/.github/workflows" "$P/node_modules/x"
commit() { git -C "$P" add -A && git -C "$P" -c user.name=t -c user.email=t@example.com commit -q -m "$1"; }
git -C "$P" init -q

echo 'node_modules' >"$P/.gitignore"
echo 'export const refund = 1' >"$P/src/refund.ts"
echo 'export const label = 1' >"$P/src/label.ts"
echo 'export const page = 1' >"$P/src/my page.ts"
echo "test('x', () => { expect(1).toBe(1) })" >"$P/src/label.dom.test.ts"
echo "const s = Bun.serve({});
test('x', () => { expect(s).toBeTruthy() })" >"$P/src/server.test.ts"
echo "import { test, expect } from '@playwright/test';
test.skip('x', () => { expect(1).toBe(1) })" >"$P/e2e/login.spec.ts"
echo "test('runs', () => { refund })" >"$P/src/silent.test.ts"
echo "test('x', () => {})" >"$P/node_modules/x/a.test.ts"
echo "import { createTestDb } from '../test/testing-db';
test('x', () => { expect(createTestDb()).toBeTruthy() })" >"$P/src/query.test.ts"
echo "export const createTestDb = () => new PGlite()" >"$P/test/testing-db.ts"
printf 'Feature: a\n  Example: one\n  Scenario Outline: two\n' >"$P/spec.feature"
echo 'export default { retries: 2 }' >"$P/playwright.config.ts"
cat >"$P/.github/workflows/ci.yml" <<'YML'
jobs:
  unit:
    steps:
      - name: run the test suite
      - run: bun test src
      - run: bun run ci:unit
      - run: bun run lint
        continue-on-error: true
    services:
      db:
        options: --health-retries 5
YML
commit 'feat: first'
echo 'export const refund = 2' >"$P/src/refund.ts"; echo "test('y', () => { expect(2).toBe(2) })" >>"$P/src/label.dom.test.ts"; commit 'fix(refund): wrong total'
echo 'export const refund = 3' >"$P/src/refund.ts"; commit 'Revert "fast refund"'
echo 'export const refund = 4' >"$P/src/refund.ts"; echo 'export const label = 2' >"$P/src/label.ts"; commit 'feat: prefix of the label, for debugging'
echo 'export const label = 3' >"$P/src/label.ts"; commit 'fix: label of one item'

out="$(bash "$SIGNALS" --target "$P" 2>&1)"
has "counts the fixes of the history" "$out" "commits: 5, fixes by subject: 3"
has "puts the file fixed most first" "$(printf '%s\n' "$out" | sed -n 4p)" "2        4  src/refund.ts"
has "counts the fixes that came with no test" "$out" "changed source with no test: 2 of 3"
has "names them" "$out" "fix: label of one item"
lacks "a fix with its test is not named" "$out" "fix(refund): wrong total"
has "reads a name with a space" "$out" "src/my page.ts"
has "counts only tracked code" "$out" "source files: 3, test files: 5"
has "guesses the sizes, a helper that opens a database included" "$out" "small 2, medium 2, large 1"
has "counts the tests written in them" "$out" "tests declared: small 3, medium 2, large 1"
has "counts the examples of the feature files" "$out" "feature files: 1, examples: 2"
has "lists the skipped test" "$out" "skipped or focused test: 1
  e2e/login.spec.ts"
has "lists the test with no assertion" "$out" "no assertion found: 1
  src/silent.test.ts"
has "shows what CI runs" "$out" "ci.yml:5:      - run: bun test src"
has "shows a script that runs a kind of test" "$out" "ci.yml:6:      - run: bun run ci:unit"
lacks "a step name is not a run" "$out" "run the test suite"
has "shows the step that cannot fail" "$out" "ci.yml:8:"
has "shows the retries" "$out" "playwright.config.ts:1:"
lacks "the health check of a service is not a retry" "$out" "health-retries"
has "limits the history" "$(bash "$SIGNALS" --target "$P" --since '2099-01-01' 2>&1)" "commits: 0"
out_history="$(bash "$SIGNALS" --target "$P" --section history 2>&1)"
has "prints one section alone" "$out_history" "src/refund.ts"
lacks "the history says nothing about tests" "$out_history" "test"
has "limits the lists" "$(bash "$SIGNALS" --target "$P" --max 0 2>&1)" "... 1 more"
if [ -z "$(git -C "$P" status --porcelain)" ]; then ok "changes no file"; else bad "changes no file"; fi

git clone -q --depth 2 "file://$P" "$FIX/shallow"
out="$(bash "$SIGNALS" --target "$FIX/shallow" --section history 2>&1)"
has "a shallow clone leaves out the commit that lists the whole tree" "$out" "commits: 1, fixes by subject: 1
left out: 1 commits"
has "and counts only what the others changed" "$out" "1        1  src/label.ts"
lacks "a file nobody changed is not counted" "$out" "my page.ts"

mkdir "$FIX/empty"
git -C "$FIX/empty" init -q
git -C "$FIX/empty" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init
out="$(bash "$SIGNALS" --target "$FIX/empty" 2>&1)"; code=$?
has "a project with no test is reported, not an error" "$code $out" "0 == history"
has "a project with no CI is reported" "$out" "no CI workflow found"
mkdir "$FIX/plain"
bash "$SIGNALS" --target "$FIX/plain" >/dev/null 2>&1; code=$?
if [ "$code" -eq 2 ]; then ok "refuses a folder outside git"; else bad "refuses a folder outside git" "exit $code"; fi

printf 'test-audit: %d passed, %d failed\n' "$PASSED" "$FAILED"
[ "$FAILED" -eq 0 ]
