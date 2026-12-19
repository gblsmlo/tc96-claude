#!/usr/bin/env bash
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAILED=0

fail() {
  printf 'fail     %s\n' "$1"
  FAILED=1
}

frontmatter_field() {
  awk -v key="$2" '
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---" { exit }
    NR > 1 && index($0, key ":") == 1 { sub("^" key ":[ ]*", ""); print; exit }
  ' "$1"
}

check_json() {
  local file
  while IFS= read -r file; do
    jq empty "$file" 2>/dev/null || fail "invalid JSON: ${file#"$REPO_DIR"/}"
  done < <(find "$REPO_DIR" -name '*.json' -not -path '*/.git/*' -not -path '*/node_modules/*')
}

check_skills() {
  local skill name
  for skill in "$REPO_DIR"/plugins/*/skills/*/SKILL.md; do
    [ -f "$skill" ] || continue
    name="$(frontmatter_field "$skill" name)"
    [ -n "$name" ] || fail "missing name: ${skill#"$REPO_DIR"/}"
    [ -n "$(frontmatter_field "$skill" description)" ] || fail "missing description: ${skill#"$REPO_DIR"/}"
    [ "$name" = "$(basename "$(dirname "$skill")")" ] || fail "name '$name' differs from its folder: ${skill#"$REPO_DIR"/}"
  done
}

check_agents() {
  local agent
  for agent in "$REPO_DIR"/plugins/*/agents/*.md "$REPO_DIR"/home/agents/*.md; do
    [ -f "$agent" ] || continue
    [ -n "$(frontmatter_field "$agent" name)" ] || fail "missing name: ${agent#"$REPO_DIR"/}"
    [ -n "$(frontmatter_field "$agent" description)" ] || fail "missing description: ${agent#"$REPO_DIR"/}"
  done
}

check_shell() {
  if command -v shellcheck >/dev/null 2>&1; then
    shellcheck -x "$REPO_DIR"/bin/*.sh || fail "shellcheck"
  else
    printf 'skip     shellcheck not found\n'
  fi
}

check_manifests() {
  if ! command -v claude >/dev/null 2>&1; then
    printf 'skip     claude CLI not found, manifests not validated\n'
    return
  fi
  local plugin
  claude plugin validate --strict "$REPO_DIR" || fail "marketplace manifest"
  for plugin in "$REPO_DIR"/plugins/*/; do
    claude plugin validate --strict "$plugin" || fail "plugin ${plugin#"$REPO_DIR"/}"
  done
}

command -v jq >/dev/null 2>&1 || { echo "error: jq is required" >&2; exit 1; }

check_json
check_skills
check_agents
check_shell
check_manifests

if [ "$FAILED" -eq 0 ]; then
  echo "validate: all checks passed"
else
  echo "validate: some checks failed"
fi
exit "$FAILED"
