#!/usr/bin/env bash
set -euo pipefail

# The reference lists are compared sorted; en_US.UTF-8 ignores case and dots
# while CI sorts in C, so a list written on a laptop failed in CI.
export LC_ALL=C

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILL_DIR="$REPO_DIR/plugins/tc96/skills/project-audit"
AUDIT="$SKILL_DIR/scripts/audit.sh"
FIXTURES="$REPO_DIR/tests/fixtures"
UPDATE=0
FAILED=0

usage() {
  cat <<EOF
Usage: tests/audit.sh [--update]

Runs the project-audit script on each audited tree and compares its report,
line by line, with tests/fixtures/<name>.expected; checks that the audit
changes no file, and that the skill's reference lists match the templates.

  --update  rewrite the .expected files from the current reports
EOF
}

for arg in "$@"; do
  case "$arg" in
    --update) UPDATE=1 ;;
    -h | --help) usage; exit 0 ;;
    *) echo "unknown option: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

report() {
  printf '%-8s %s\n' "$1" "$2"
}

fail() {
  report fail "$1"
  FAILED=1
}

tree_sum() {
  (cd "$1" && find . -type f -not -name '.DS_Store' | sort | xargs cksum)
}

# The plugin version changes on every release; the report is compared without it.
audit_report() {
  "$AUDIT" --target "$1" | sed -E 's/tc96 plugin [0-9][^ ]* runs/tc96 plugin <version> runs/'
}

check_tree() {
  local name="$1" dir="$2" expected="$FIXTURES/$1.expected" before actual
  before="$(tree_sum "$dir")"
  actual="$(audit_report "$dir")"
  [ "$before" = "$(tree_sum "$dir")" ] || fail "$name: the audit changed files"
  if [ "$UPDATE" -eq 1 ]; then
    printf '%s\n' "$actual" >"$expected"
    report updated "$name"
  elif [ ! -f "$expected" ]; then
    fail "$name: no ${expected#"$REPO_DIR"/}; run tests/audit.sh --update"
  elif diff -u "$expected" <(printf '%s\n' "$actual"); then
    report ok "$name"
  else
    fail "$name: report differs from ${expected#"$REPO_DIR"/}"
  fi
}

# The lists the script reads are copies of what new-project.sh installs.
check_references() {
  local files denies
  files="$(cd "$REPO_DIR/tests/consumers/monorepo" && find . -type f -not -name '.DS_Store' | sed 's|^\./||' | grep -v billing | sort)"
  denies="$(jq -r '.permissions.deny[]' "$REPO_DIR/templates/base/.claude/settings.json")"
  if [ "$UPDATE" -eq 1 ]; then
    printf '%s\n' "$files" >"$SKILL_DIR/references/monorepo-files.txt"
    printf '%s\n' "$denies" >"$SKILL_DIR/references/denies.txt"
    report updated "project-audit references"
    return
  fi
  diff -u "$SKILL_DIR/references/monorepo-files.txt" <(printf '%s\n' "$files") >/dev/null ||
    fail "references/monorepo-files.txt differs from tests/consumers/monorepo; run tests/audit.sh --update"
  diff -u "$SKILL_DIR/references/denies.txt" <(printf '%s\n' "$denies") >/dev/null ||
    fail "references/denies.txt differs from templates/base/.claude/settings.json; run tests/audit.sh --update"
}

command -v jq >/dev/null 2>&1 || { echo "error: jq is required" >&2; exit 1; }

check_references
check_tree legacy-monorepo "$FIXTURES/legacy-monorepo"
check_tree consumer-monorepo "$REPO_DIR/tests/consumers/monorepo"

exit "$FAILED"
