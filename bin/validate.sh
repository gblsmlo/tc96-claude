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

check_templates_index() {
  local index="$REPO_DIR/templates/base/docs/README.md" file
  [ -f "$index" ] || { fail "missing templates/base/docs/README.md"; return; }
  while IFS= read -r file; do
    grep -Fq "$(basename "$file")" "$index" ||
      fail "not in templates/base/docs/README.md: ${file#"$REPO_DIR"/}"
  done < <(find "$REPO_DIR/templates/base" "$REPO_DIR/templates/single" "$REPO_DIR/templates/monorepo" -type f -not -name '.DS_Store')
}

# Prints "<file>\t<target>" for each relative Markdown link outside code.
relative_links() {
  awk '
    /^[ \t]*```/ { fence = !fence; next }
    fence { next }
    {
      line = $0
      gsub(/`[^`]*`/, "", line)
      while (match(line, /\]\([^)[:space:]]+\)/)) {
        target = substr(line, RSTART + 2, RLENGTH - 3)
        line = substr(line, RSTART + RLENGTH)
        if (target ~ /^[a-z]+:/ || target ~ /^#/) continue
        sub(/#.*/, "", target)
        print FILENAME "\t" target
      }
    }
  ' "$@"
}

# The installed consumers are what a project gets, so their links must resolve.
check_links() {
  local doc file target
  while IFS= read -r doc; do
    while IFS="$(printf '\t')" read -r file target; do
      [ -e "$(dirname "$file")/$target" ] ||
        fail "broken link in ${file#"$REPO_DIR"/}: $target"
    done < <(relative_links "$doc")
  done < <(find "$REPO_DIR/tests/consumers" -name '*.md')
}

# A rule ID is defined by "- **`ID`**", "- **`ID` Title.**", "- **ID — Title.**" or
# a table row "| `ID` |", in a file whose frontmatter lists the ID's prefix in
# `defines:` (a foundation, a tool guide or a skill's rules catalog).
RULE_ID='[A-Z][A-Z0-9]*(-[A-Z][A-Z0-9]*)*-[0-9]{2}'

declared_prefixes() {
  awk '
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---" { exit }
    /^defines:/ {
      line = $0
      sub(/^defines:[ ]*/, "", line)
      sub(/[ ]+#.*$/, "", line)
      gsub(/[][,]/, " ", line)
      print line
      exit
    }
  ' "$1"
}

defined_rule_ids() {
  local root file prefixes id
  for root in docs/foundations templates/base/docs/foundations templates/base/docs/stack plugins/tc96/docs plugins/tc96/skills; do
    [ -d "$REPO_DIR/$root" ] || continue
    while IFS= read -r file; do
      prefixes="$(declared_prefixes "$file")"
      [ -n "$prefixes" ] || continue
      grep -Eo "^(- \*\*\`?${RULE_ID}[\`* ]|\| \`${RULE_ID}\` \|)" "$file" | grep -Eo "$RULE_ID" |
        while IFS= read -r id; do
          case " $prefixes " in *" ${id%-[0-9][0-9]} "*) printf '%s\n' "$id" ;; esac
        done
    done < <(find "$REPO_DIR/$root" -name '*.md' -type f)
  done | sort -u
}

# One process substitution for the whole scan: macOS bash 3.2 aborts (malloc)
# after a few hundred nested ones.
check_rule_ids() {
  local defined file id dirs=() tab
  tab="$(printf '\t')"
  defined="$(mktemp)"
  defined_rule_ids >"$defined"
  for id in plugins/tc96/skills plugins/tc96/agents plugins/tc96/hooks home/agents; do
    [ -d "$REPO_DIR/$id" ] && dirs+=("$REPO_DIR/$id")
  done
  if [ "${#dirs[@]}" -gt 0 ]; then
    while IFS="$tab" read -r file id; do
      fail "undefined rule ID in ${file#"$REPO_DIR"/}: $id"
    done < <(
      grep -rIEo "(^|[^A-Za-z0-9-])$RULE_ID($|[^A-Za-z0-9-])" "${dirs[@]}" 2>/dev/null |
        sed -E "s/^([^:]+):[^A-Z]*($RULE_ID).*/\\1$tab\\2/" | sort -u |
        awk -F "$tab" 'NR == FNR { known[$1] = 1; next } !($2 in known)' "$defined" -
    )
  fi
  rm -f "$defined"
}

check_consumers() {
  "$REPO_DIR/tests/smoke.sh" || fail "consumer projects (tests/smoke.sh)"
}

check_shell() {
  if command -v shellcheck >/dev/null 2>&1; then
    shellcheck -x "$REPO_DIR"/bin/*.sh "$REPO_DIR"/tests/*.sh || fail "shellcheck"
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
check_templates_index
check_consumers
check_links
check_rule_ids
check_shell
check_manifests

if [ "$FAILED" -eq 0 ]; then
  echo "validate: all checks passed"
else
  echo "validate: some checks failed"
fi
exit "$FAILED"
