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
  local index="$REPO_DIR/plugins/tc96/docs/README.md" file
  [ -f "$index" ] || { fail "missing plugins/tc96/docs/README.md"; return; }
  while IFS= read -r file; do
    grep -Fq "$(basename "$file")" "$index" ||
      fail "not in plugins/tc96/docs/README.md: ${file#"$REPO_DIR"/}"
  done < <(find "$REPO_DIR/templates/base" "$REPO_DIR/templates/single" "$REPO_DIR/templates/monorepo" -type f -not -name '.DS_Store' -not -name 'knowledge.txt')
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

# Prints "<id>\t<file>" for each definition of a rule ID.
rule_definitions() {
  local root file prefixes id tab
  tab="$(printf '\t')"
  for root in docs/foundations plugins/tc96/docs plugins/tc96/skills; do
    [ -d "$REPO_DIR/$root" ] || continue
    while IFS= read -r file; do
      prefixes="$(declared_prefixes "$file")"
      [ -n "$prefixes" ] || continue
      grep -Eo "^(- \*\*\`?${RULE_ID}[\`* ]|\| \`${RULE_ID}\` \|)" "$file" | grep -Eo "$RULE_ID" |
        while IFS= read -r id; do
          case " $prefixes " in *" ${id%-[0-9][0-9]} "*) printf '%s%s%s\n' "$id" "$tab" "${file#"$REPO_DIR"/}" ;; esac
        done
    done < <(find "$REPO_DIR/$root" -name '*.md' -type f)
  done
}

defined_rule_ids() {
  rule_definitions | cut -f1 | sort -u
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

# KNOW-12: a rule ID has one definition. Several files may share a prefix, never an ID.
check_one_definer() {
  local allowed=" " tab id files
  # Known duplicates the owner has not resolved. Do not add to this list.
  # bun-test.md, the router bun-tests.md and its leaves define the same IDs
  allowed="$allowed BUN-TEST-01 BUN-TEST-02 BUN-TEST-03 BUN-TEST-04 BUN-TEST-05
    BUN-TEST-06 BUN-TEST-07 BUN-TEST-08 BUN-TEST-09 BUN-TEST-10
    BUN-TEST-11 BUN-TEST-12 BUN-TEST-13 BUN-TEST-14 BUN-TEST-15
    BUN-TEST-16 BUN-TEST-17 BUN-TEST-18 BUN-TEST-19 BUN-TEST-20
    BUN-TEST-21 BUN-TEST-22 BUN-TEST-23 BUN-TEST-24 BUN-TEST-25
    BUN-TEST-26 BUN-TEST-27 BUN-TEST-28 BUN-TEST-29 BUN-TEST-30
    BUN-TEST-31 BUN-TEST-32 BUN-TEST-33 "
  # elysia.md restates rows of the elysia leaf guides
  allowed="$allowed ELYSIA-CORE-01 ELYSIA-CORE-03 ELYSIA-CORE-06 ELYSIA-LIFE-01
    ELYSIA-LIFE-02 ELYSIA-LIFE-03 ELYSIA-TYPE-01 ELYSIA-TYPE-06
    ELYSIA-TYPE-08 ELYSIA-TYPE-09 ELYSIA-TYPE-11 "
  # react-js.md restates rows of the react leaf guides
  allowed="$allowed REACT-ASYNC-03 REACT-ASYNC-08 REACT-ASYNC-09 REACT-DOM-01
    REACT-EFFECT-04 REACT-EFFECT-05 REACT-EFFECT-06 REACT-FORM-03
    REACT-HOOK-01 REACT-HOOK-02 REACT-HOOK-03 REACT-PAT-01 REACT-PAT-03
    REACT-PERF-01 REACT-RSC-03 REACT-RSC-06 "
  allowed="$(printf '%s' "$allowed" | tr -s '\n ' '  ') "
  tab="$(printf '\t')"
  while IFS="$tab" read -r id files; do
    case "$allowed" in *" $id "*) continue ;; esac
    fail "rule ID defined in more than one file: $id ($files)"
  done < <(
    rule_definitions | sort -u |
      awk -F "$tab" '{ n[$1]++; f[$1] = f[$1] ? f[$1] ", " $2 : $2 } END { for (i in n) if (n[i] > 1) print i "\t" f[i] }' | sort
  )
}

# KNOW-12: templates hold maps only; foundations and stack guides are projected.
check_templates_maps() {
  local file name
  while IFS= read -r file; do
    [ -z "$(declared_prefixes "$file")" ] || fail "template defines rule prefixes: ${file#"$REPO_DIR"/}"
  done < <(find "$REPO_DIR/templates" -name '*.md' -type f)
  while IFS= read -r file; do
    name="${file#"$REPO_DIR"/}"
    [ "$(basename "$file")" = README.md ] || fail "templates hold maps only, project it from plugins/tc96/docs instead: $name"
  done < <(find "$REPO_DIR/templates/base/docs/foundations" "$REPO_DIR/templates/base/docs/stack" -type f -not -name '.DS_Store' 2>/dev/null)
}

# KNOW-12: every manifest path exists; every foundation is in the manifest.
check_manifest() {
  local manifest="$REPO_DIR/templates/base/knowledge.txt" docs="$REPO_DIR/plugins/tc96/docs" rel file
  [ -f "$manifest" ] || { fail "missing templates/base/knowledge.txt"; return; }
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    [ -f "$docs/$rel" ] || fail "knowledge.txt lists a missing file: plugins/tc96/docs/$rel"
  done <"$manifest"
  while IFS= read -r file; do
    grep -Fxq "${file#"$docs"/}" "$manifest" || fail "foundation not in templates/base/knowledge.txt: ${file#"$REPO_DIR"/}"
  done < <(find "$docs/foundations" -name '*.md' -type f | sort)
}

# KNOW-13: an origin links only to files under plugins/tc96/docs.
check_origin_links() {
  local docs="$REPO_DIR/plugins/tc96/docs" file target resolved tab files=()
  tab="$(printf '\t')"
  [ -d "$docs" ] || return 0
  while IFS= read -r file; do
    files+=("$file")
  done < <(find "$docs" -name '*.md' -type f | sort)
  [ "${#files[@]}" -gt 0 ] || return 0
  while IFS="$tab" read -r file target; do
    if [ ! -e "$(dirname "$file")/$target" ]; then
      fail "broken link in ${file#"$REPO_DIR"/}: $target"
      continue
    fi
    resolved="$(cd "$(dirname "$file")/$target" 2>/dev/null && pwd)" ||
      resolved="$(cd "$(dirname "$file")/$(dirname "$target")" && pwd)"
    case "$resolved/" in
      "$docs"/*) ;;
      *) fail "link leaves plugins/tc96/docs in ${file#"$REPO_DIR"/}: $target" ;;
    esac
  done < <(relative_links "${files[@]}")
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
check_one_definer
check_templates_maps
check_manifest
check_origin_links
check_shell
check_manifests

if [ "$FAILED" -eq 0 ]; then
  echo "validate: all checks passed"
else
  echo "validate: some checks failed"
fi
exit "$FAILED"
