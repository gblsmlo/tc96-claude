#!/usr/bin/env bash
# Read-only signals for a test audit: where the code broke before, what tests exist, and what CI
# runs. It reads names, text and git history; it runs no test and writes nothing in the project.
set -uo pipefail
export LC_ALL=C

TARGET="$PWD"
SINCE="12 months ago"
MAX=15
SECTION=all

usage() {
  cat <<EOF
Usage: signals.sh [--target <dir>] [--since <git date>] [--max <n>] [--section <name>]

Prints three sections, or the one named:
  history  source files by fix commits, then commits
  tests    fixed files with no test of their name, test files by guessed size, skipped or
           focused tests, files with no assertion
  ci       workflow lines that run tests, steps that cannot fail, retries
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --target | --since | --max | --section)
      [ $# -gt 1 ] || { usage >&2; exit 2; }
      case "$1" in --target) TARGET="$2" ;; --since) SINCE="$2" ;; --max) MAX="$2" ;; --section) SECTION="$2" ;; esac
      shift 2
      ;;
    -h | --help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done
case "$MAX" in '' | *[!0-9]*) echo "error: --max takes a number" >&2; exit 2 ;; esac
case "$SECTION" in all | history | tests | ci) ;; *) echo "error: --section takes history, tests or ci" >&2; exit 2 ;; esac
cd "$TARGET" 2>/dev/null || { echo "error: $TARGET is not a directory" >&2; exit 2; }
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "error: $TARGET is not in a git repository" >&2; exit 2; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

CODE='\.(ts|tsx|js|jsx|mjs|cjs|mts|cts|py|go|rs|java|kt|rb|cs|php|swift|vue|svelte)$'
TEST='(\.(test|tests|spec|cy)\.[a-z]+$|_(test|spec)\.[a-z]+$|(^|/)test_[^/]*\.py$|(Test|Tests|IT)\.(java|kt|cs|php|swift)$)'
SKIP_PATH='(^|/)(node_modules|vendor|dist|build|coverage|generated|__generated__|fixtures|__fixtures__|__mocks__)/|\.d\.[cm]?ts$|\.(gen|stories|config)\.[a-z]+$'

git -c core.quotePath=false ls-files | grep -E "$CODE" | grep -vE "$SKIP_PATH" |
  while IFS= read -r file; do if [ -f "$file" ]; then printf '%s\n' "$file"; fi; done | sort >"$TMP/code"
grep -E "$TEST" "$TMP/code" >"$TMP/tests"
grep -vE "$TEST" "$TMP/code" >"$TMP/source"

count() { wc -l <"$1" | tr -d ' '; }
tests_matching() { tr '\n' '\0' <"$TMP/tests" | xargs -0 grep -lE "$1" /dev/null 2>/dev/null | sort; }
show() {
  head -n "$MAX" "$1" | sed 's/^/  /'
  if [ "$(count "$1")" -gt "$MAX" ]; then echo "  ... $(($(count "$1") - MAX)) more"; fi
}

git -c core.quotePath=false log --since="$SINCE" --no-merges --no-renames --relative --format='@%s' --name-only >"$TMP/log" 2>/dev/null

# Test names reduced to the name of what they test: a.dom.test.tsx, a_test.go, test_a.py, ATest.java -> a, A.
sed -E 's#.*/##; s/\.(test|tests|spec|cy)\.[a-z]+$//; s/\.(dom|int|integration|unit|e2e)$//; s/_(test|spec)\.[a-z]+$//; s/^test_(.*)\.py$/\1/; s/(Test|Tests|IT)\.[a-z]+$//' "$TMP/tests" | sort -u >"$TMP/tested"
awk -v hot="$TMP/hot" -v summary="$TMP/summary" '
  FILENAME == ARGV[1] { source[$0] = 1; next }
  FILENAME == ARGV[2] { tested[$0] = 1; next }
  /^@/ {
    s = tolower($0)
    fix = (s ~ /^@(fix|hotfix|revert)[(:! ]/ || s ~ /(^|[^a-z])(bug|bugs|bugfix|regression)([^a-z]|$)/)
    total++; if (fix) total_fix++
    next
  }
  $0 in source { commits[$0]++; if (fix) fixes[$0]++ }
  END {
    printf "commits: %d, fixes by subject: %d\n", total, total_fix >summary
    for (f in commits) {
      name = f; sub(/.*\//, "", name); sub(/\.[a-z]+$/, "", name)
      printf "%d\t%d\t%s\t%s\n", fixes[f], commits[f], (name in tested) ? "yes" : "no", f >hot
    }
  }
' "$TMP/source" "$TMP/tested" "$TMP/log"
if [ -s "$TMP/hot" ]; then sort -t "$(printf '\t')" -k1,1nr -k2,2nr -k4,4 "$TMP/hot" -o "$TMP/hot"; else : >"$TMP/hot"; fi

print_history() {
  echo "== history (since $SINCE)"
  [ "$(git rev-parse --is-shallow-repository)" = false ] || echo "warning: shallow clone, older commits are missing"
  cat "$TMP/summary"
  echo "fixes  commits  file"
  head -n "$MAX" "$TMP/hot" | awk -F '\t' '{ printf "%5d  %7d  %s\n", $1, $2, $4 }'
}

print_tests() {
  echo "== tests"
  echo "source files: $(count "$TMP/source"), test files: $(count "$TMP/tests")"
  awk -F '\t' '$1 > 0 && $3 == "no" { print $4 }' "$TMP/hot" >"$TMP/untested"
  echo "fixed files with no test of the same name: $(count "$TMP/untested")"; show "$TMP/untested"
  if [ -s "$TMP/tests" ]; then
    {
      grep -E '(^|/)(e2e|cypress)/|\.cy\.[a-z]+$' "$TMP/tests"
      tests_matching '(from|require\(|import) ?["'\''](@playwright/|playwright|cypress|puppeteer|selenium-webdriver|webdriverio|detox)|(from|import) (playwright|selenium)'
    } | sort -u >"$TMP/large"
    tests_matching 'testcontainers|Bun\.(serve|spawn|spawnSync)\(|createServer\(|\.listen\(|child_process|new (Pool|PrismaClient|PGlite|Redis)\(|drizzle\(|httptest\.NewServer|sql\.Open\(|import subprocess|psycopg|sqlalchemy' |
      comm -23 - "$TMP/large" >"$TMP/medium"
    echo "guessed size, from text: small $(($(count "$TMP/tests") - $(count "$TMP/medium") - $(count "$TMP/large"))), medium $(count "$TMP/medium"), large $(count "$TMP/large")"
    echo "medium:"; show "$TMP/medium"
    echo "large:"; show "$TMP/large"

    tests_matching '(describe|context|it|test|suite)\.(skip|only|todo|fixme|skipIf)([^a-zA-Z]|$)|(^|[^a-zA-Z.])(xit|xtest|xdescribe|fit|fdescribe)\(|mark\.(skip|xfail)|(^|[^a-zA-Z])t\.Skip|#\[ignore|@(Disabled|Ignore)([^a-zA-Z]|$)' >"$TMP/skipped"
    echo "files with a skipped or focused test: $(count "$TMP/skipped")"; show "$TMP/skipped"

    tests_matching 'expect|assert|should|(^|[^a-zA-Z])t\.(Error|Fatal|Fail)|verify\(' >"$TMP/asserting"
    comm -23 "$TMP/tests" "$TMP/asserting" >"$TMP/silent"
    echo "test files with no assertion found: $(count "$TMP/silent")"; show "$TMP/silent"
  fi
}

print_ci() {
  echo "== ci"
  git -c core.quotePath=false ls-files | grep -E '(^|/)(\.github/workflows/[^/]+\.ya?ml|\.gitlab-ci\.ya?ml|\.circleci/config\.yml|azure-pipelines\.yml|bitbucket-pipelines\.yml|Jenkinsfile)$' >"$TMP/ci"
  if [ -s "$TMP/ci" ]; then
    echo "lines that run tests:"
    tr '\n' '\0' <"$TMP/ci" | xargs -0 grep -nE '(^|[^a-zA-Z])(test|tests|vitest|jest|pytest|playwright|cypress|coverage)([^a-zA-Z]|$)' /dev/null |
      grep -vE ':[0-9]+: *(#|(- )?(name|uses|path|key|if|needs|id):)' >"$TMP/runs"
    if [ -s "$TMP/runs" ]; then show "$TMP/runs"; else echo "  none found"; fi
    echo "steps that cannot fail:"
    tr '\n' '\0' <"$TMP/ci" | xargs -0 grep -nE 'continue-on-error: *true|\|\| *true|allow_failure: *true' /dev/null >"$TMP/soft"
    if [ -s "$TMP/soft" ]; then show "$TMP/soft"; else echo "  none found"; fi
  else
    echo "no CI workflow found"
  fi
  echo "retries:"
  git -c core.quotePath=false grep -nIE '(^|[^a-zA-Z])(retries|retry|reruns|flakyTestRetries)["'\'']?( *[:=(]|[ =][0-9])' -- \
    '*playwright.config.*' '*vitest.config.*' '*jest.config.*' '*cypress.config.*' '*bunfig.toml' '*pytest.ini' \
    '*pyproject.toml' '*package.json' '*.github/workflows/*' >"$TMP/retries" 2>/dev/null
  if [ -s "$TMP/retries" ]; then show "$TMP/retries"; else echo "  none found"; fi
}

case "$SECTION" in
  all) print_history; echo; print_tests; echo; print_ci ;;
  *) "print_$SECTION" ;;
esac
