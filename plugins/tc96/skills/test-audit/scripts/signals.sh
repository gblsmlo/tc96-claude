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
  tests    fixes that changed source with no test, test files and tests by guessed size,
           feature files, skipped or focused tests, files with no assertion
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
grep -vE "$TEST" "$TMP/code" | grep -vE '(^|/)(tests?|__tests__|testing|e2e)/' >"$TMP/source"

count() { wc -l <"$1" | tr -d ' '; }
tests_matching() { tr '\n' '\0' <"$TMP/tests" | xargs -0 grep -lE "$1" /dev/null 2>/dev/null | sort; }
# Tests written in the files of a list, each table of cases counted once.
declared() {
  if [ -s "$1" ]; then
    tr '\n' '\0' <"$1" | xargs -0 cat |
      grep -cE '^[[:space:]]*((it|test)(\.[a-zA-Z]+(\([^)]*\))?)*[[:space:]]*[(`]|(async )?def test_|func Test|@Test([^a-zA-Z]|$)|#\[(tokio::)?test\])'
  else
    echo 0
  fi
}
show() {
  head -n "$MAX" "$1" | sed 's/^/  /'
  if [ "$(count "$1")" -gt "$MAX" ]; then echo "  ... $(($(count "$1") - MAX)) more"; fi
}

# The oldest commits of a shallow clone list the whole tree as added, so they are left out.
shallow="$(git rev-parse --git-path shallow)"
if [ -s "$shallow" ]; then cp "$shallow" "$TMP/shallow"; else : >"$TMP/shallow"; fi
git -c core.quotePath=false log --since="$SINCE" --no-merges --no-renames --relative --format='@%H %s' --name-only >"$TMP/log" 2>/dev/null

: >"$TMP/hot"
: >"$TMP/untested"
# The pattern goes by the environment: -v would read its backslashes as escapes.
TEST_PATTERN="$TEST" awk -v hot="$TMP/hot" -v summary="$TMP/summary" -v untested="$TMP/untested" '
  BEGIN { test = ENVIRON["TEST_PATTERN"] }
  function close_commit() {
    if (fix && has_source) { fixes_source++; if (!has_test) { without++; print subject >untested } }
    fix = has_source = has_test = 0
  }
  FILENAME == ARGV[1] { boundary[$0] = 1; next }
  FILENAME == ARGV[2] { source[$0] = 1; next }
  /^@[0-9a-f]+ / {
    close_commit()
    hash = substr($1, 2); skip = (hash in boundary); if (skip) { skipped++; next }
    subject = substr(hash, 1, 8) substr($0, length($1) + 1)
    s = tolower(substr($0, length($1) + 2))
    fix = (s ~ /^(fix|hotfix|revert)[(:! ]/ || s ~ /(^|[^a-z])(bug|bugs|bugfix|regression)([^a-z]|$)/)
    total++; if (fix) total_fix++
    next
  }
  skip { next }
  $0 ~ test || /\.feature$/ { has_test = 1 }
  $0 in source { has_source = 1; commits[$0]++; if (fix) fixes[$0]++ }
  END {
    close_commit()
    printf "commits: %d, fixes by subject: %d\n", total, total_fix >summary
    if (skipped) printf "left out: %d commits at the edge of the shallow clone\n", skipped >summary
    printf "fixes that changed source with no test: %d of %d\n", without, fixes_source >(summary ".tests")
    for (f in commits) printf "%d\t%d\t%s\n", fixes[f], commits[f], f >hot
  }
' "$TMP/shallow" "$TMP/source" "$TMP/log"
sort -t "$(printf '\t')" -k1,1nr -k2,2nr -k3,3 "$TMP/hot" -o "$TMP/hot"

print_history() {
  echo "== history (since $SINCE)"
  [ "$(git rev-parse --is-shallow-repository)" = false ] || echo "warning: shallow clone, older commits are missing: git fetch --filter=blob:none --unshallow, in a copy"
  cat "$TMP/summary"
  echo "fixes  commits  file"
  head -n "$MAX" "$TMP/hot" | awk -F '\t' '{ printf "%5d  %7d  %s\n", $1, $2, $3 }'
}

print_tests() {
  echo "== tests"
  echo "source files: $(count "$TMP/source"), test files: $(count "$TMP/tests")"
  cat "$TMP/summary.tests"; show "$TMP/untested"
  git -c core.quotePath=false ls-files | grep -E '\.feature$' | grep -vE "$SKIP_PATH" >"$TMP/features"
  if [ -s "$TMP/features" ]; then
    examples="$(tr '\n' '\0' <"$TMP/features" | xargs -0 cat | grep -cE '^[[:space:]]*(Example|Scenario|Scenario Outline|Scenario Template):')"
    echo "feature files: $(count "$TMP/features"), examples: $examples; not in the sizes below"
  fi
  if [ -s "$TMP/tests" ]; then
    {
      grep -E '(^|/)(e2e|cypress)/|\.cy\.[a-z]+$' "$TMP/tests"
      tests_matching '(from|require\(|import) ?["'\''](@playwright/|playwright|cypress|puppeteer|selenium-webdriver|webdriverio|detox)|(from|import) (playwright|selenium)'
    } | sort -u >"$TMP/large"
    started='testcontainers|Bun\.(serve|spawn|spawnSync)\(|createServer\(|\.listen\(|child_process|new (Pool|PrismaClient|PGlite|Redis)\(|PGlite\.create\(|drizzle\(|httptest\.NewServer|sql\.Open\(|import subprocess|psycopg|sqlalchemy'
    {
      tests_matching "$started"
      # A helper that starts one makes every test that imports it medium.
      git -c core.quotePath=false ls-files | grep -E "$CODE" | grep -vE "$TEST" |
        grep -E '(^|/)(tests?|testing|test-[a-z]+|__tests__|fixtures|helpers|support)(/|\.[a-z]+$)|(^|/)[^/]*(test|testing)[^/]*\.[a-z]+$' |
        tr '\n' '\0' | xargs -0 grep -lE "$started" /dev/null 2>/dev/null |
        sed -E 's/\.[a-z]+$//; s#/(index|mod|src|src/index)$##; s#.*/##' | sort -u | grep -E '^[A-Za-z0-9_-]{4,}$' >"$TMP/helpers"
      if [ -s "$TMP/helpers" ]; then
        tests_matching "(from|import|require\\() ?[\"']([^\"']*/)?($(paste -sd '|' "$TMP/helpers"))(\\.[a-z]+)?[\"']"
      fi
    } | sort -u | comm -23 - "$TMP/large" >"$TMP/medium"
    echo "files by guessed size, from text: small $(($(count "$TMP/tests") - $(count "$TMP/medium") - $(count "$TMP/large"))), medium $(count "$TMP/medium"), large $(count "$TMP/large")"
    comm -23 "$TMP/tests" "$TMP/medium" | comm -23 - "$TMP/large" >"$TMP/small"
    echo "tests declared: small $(declared "$TMP/small"), medium $(declared "$TMP/medium"), large $(declared "$TMP/large")"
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
    tr '\n' '\0' <"$TMP/ci" | xargs -0 grep -nE '(^|[^a-zA-Z])(test|tests|unit|vitest|jest|pytest|playwright|cypress|cucumber|bdd|e2e|coverage)([^a-zA-Z]|$)' /dev/null |
      awk '{ line = $0; sub(/^[^:]*:[0-9]+: */, "", line); sub(/^- /, "", line) }
        line ~ /^(run|script):/ || (line !~ /^#/ && line !~ /^["A-Za-z_$][^ ]*:( |$)/)' >"$TMP/runs"
    if [ -s "$TMP/runs" ]; then show "$TMP/runs"; else echo "  none found"; fi
    echo "steps that cannot fail:"
    tr '\n' '\0' <"$TMP/ci" | xargs -0 grep -nE 'continue-on-error: *true|\|\| *true|allow_failure: *true' /dev/null >"$TMP/soft"
    if [ -s "$TMP/soft" ]; then show "$TMP/soft"; else echo "  none found"; fi
  else
    echo "no CI workflow found"
  fi
  echo "retries:"
  git -c core.quotePath=false grep -nIE '(^|[^a-zA-Z-]|[^a-z]--)(retries|retry|reruns|flakyTestRetries)["'\'']?( *[:=(]|[ =][0-9])' -- \
    '*playwright.config.*' '*vitest.config.*' '*jest.config.*' '*cypress.config.*' '*bunfig.toml' '*pytest.ini' \
    '*pyproject.toml' '*package.json' '*.github/workflows/*' >"$TMP/retries" 2>/dev/null
  if [ -s "$TMP/retries" ]; then show "$TMP/retries"; else echo "  none found"; fi
}

case "$SECTION" in
  all) print_history; echo; print_tests; echo; print_ci ;;
  *) "print_$SECTION" ;;
esac
