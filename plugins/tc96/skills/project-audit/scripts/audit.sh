#!/usr/bin/env bash
# Read-only audit of a monorepo against the tc96 adoption levels.
# Prints one line per check, then the level reached and the next check.
set -uo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN_DIR="$(cd "$SKILL_DIR/../.." && pwd)"
PLUGIN_DOCS="$PLUGIN_DIR/docs"
FILES_LIST="$SKILL_DIR/references/monorepo-files.txt"
DENIES_LIST="$SKILL_DIR/references/denies.txt"
TARGET="$PWD"

usage() {
  cat <<EOF
Usage: audit.sh [--target <dir>]

Checks a monorepo against the adoption levels L1 to L6 and changes nothing.
Statuses: pass, fail, decide (the person decides, then a decision record with
"Audit: <key>" makes it pass), judge (a review skill settles it, then a
decision record with "Audit: <key>" makes it pass), skip.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --target=*) TARGET="${1#--target=}" ;;
    --target) shift; [ $# -gt 0 ] || { usage >&2; exit 2; }; TARGET="$1" ;;
    -h | --help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

[ -d "$TARGET" ] || { echo "error: $TARGET is not a directory" >&2; exit 2; }
TARGET="$(cd "$TARGET" && pwd)"
command -v jq >/dev/null 2>&1 || { echo "error: jq is required" >&2; exit 2; }

PKG="$TARGET/package.json"
RESULTS=""

# $1 status, $2 key, $3 level, $4 message
report() {
  printf '%-7s %-19s L%s  %s\n' "$1" "$2" "$3" "$4"
  RESULTS="$RESULTS$1 $2 $3 $4
"
}

frontmatter_field() {
  awk -v key="$2" '
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---" { exit }
    NR > 1 && index($0, key ":") == 1 { sub("^" key ":[ ]*", ""); print; exit }
  ' "$1"
}

# A decision record in docs/decisions/ with a line "Audit: ... <key> ...".
decided() {
  [ -d "$TARGET/docs/decisions" ] || return 1
  grep -lE "^Audit:.*(^|[ ,\`])${1//./\\.}([ ,\`.]|\$)" "$TARGET"/docs/decisions/*.md >/dev/null 2>&1
}

# $1 key, $2 level, $3 message: decide, or pass when a decision records it.
decide() {
  if decided "$1"; then
    report pass "$1" "$2" "$3; kept by a decision record"
  else
    report decide "$1" "$2" "$3"
  fi
}

# $1 key, $2 level, $3 message: judge, or pass when a review record settles it.
judge() {
  if decided "$1"; then
    report pass "$1" "$2" "settled by a review record"
  else
    report judge "$1" "$2" "$3"
  fi
}

join_lines() {
  tr '\n' ' ' | sed 's/ *$//'
}

# --- workspaces --------------------------------------------------------------

WORKSPACES=""
if [ -f "$PKG" ]; then
  while IFS= read -r pattern; do
    [ -n "$pattern" ] || continue
    for dir in "$TARGET"/$pattern; do
      [ -f "$dir/package.json" ] || continue
      WORKSPACES="$WORKSPACES${dir#"$TARGET"/}
"
    done
  done < <(jq -r '(.workspaces | if type == "object" then .packages else . end) // [] | .[]' "$PKG" 2>/dev/null)
fi

all_dependency_names() {
  {
    jq -r '(.dependencies // {}) + (.devDependencies // {}) + (.catalog // {}) + ((.workspaces | if type == "object" then .catalog else {} end) // {}) | keys[]' "$PKG" 2>/dev/null
    while IFS= read -r ws; do
      [ -n "$ws" ] || continue
      jq -r '(.dependencies // {}) + (.devDependencies // {}) | keys[]' "$TARGET/$ws/package.json" 2>/dev/null
    done <<<"$WORKSPACES"
  } | sort -u
}

# --- L0 ----------------------------------------------------------------------

version="$(jq -r '.version' "$PLUGIN_DIR/.claude-plugin/plugin.json" 2>/dev/null)"
report pass harness.plugin 0 "tc96 plugin ${version:-unknown} runs this audit"

# --- L1 installed ------------------------------------------------------------

if [ ! -f "$TARGET/AGENTS.md" ]; then
  report fail install.agents 1 "no AGENTS.md: run bin/new-project.sh --monorepo"
else
  missing=""
  for heading in "Commands" "Boundaries" "Which source wins" "References"; do
    grep -q "^## $heading" "$TARGET/AGENTS.md" || missing="$missing, $heading"
  done
  if [ -n "$missing" ]; then
    report fail install.agents 1 "AGENTS.md lacks the sections ${missing#, }: merge the template's sections by hand"
  else
    report pass install.agents 1 "AGENTS.md has the template's sections"
  fi
fi

if [ ! -f "$TARGET/CLAUDE.md" ]; then
  report fail install.claude 1 "no CLAUDE.md: create it with the single line @AGENTS.md"
elif [ "$(grep -v '^[[:space:]]*$' "$TARGET/CLAUDE.md" | head -1)" = "@AGENTS.md" ]; then
  report pass install.claude 1 "CLAUDE.md imports AGENTS.md"
else
  report fail install.claude 1 "CLAUDE.md does not start with @AGENTS.md: move its rules into AGENTS.md"
fi

settings="$TARGET/.claude/settings.json"
if [ ! -f "$settings" ]; then
  report fail install.settings 1 "no .claude/settings.json: run bin/new-project.sh --monorepo"
else
  missing=""
  while IFS= read -r deny; do
    [ -n "$deny" ] || continue
    jq -e --arg d "$deny" '(.permissions.deny // []) | index($d)' "$settings" >/dev/null 2>&1 || missing="$missing $deny"
  done <"$DENIES_LIST"
  if [ -n "$missing" ]; then
    report fail install.settings 1 ".claude/settings.json lacks the denies:$missing"
  else
    report pass install.settings 1 ".claude/settings.json holds every deny of the template"
  fi
fi

missing_count=0
first_missing=""
while IFS= read -r rel; do
  [ -n "$rel" ] || continue
  if [ ! -f "$TARGET/$rel" ]; then
    missing_count=$((missing_count + 1))
    [ -n "$first_missing" ] || first_missing="$rel"
  fi
done <"$FILES_LIST"
if [ "$missing_count" -gt 0 ]; then
  report fail install.docs 1 "$missing_count template files missing, first $first_missing: run bin/new-project.sh --monorepo"
else
  report pass install.docs 1 "every file a new monorepo gets exists"
fi

long=""
for file in AGENTS.md CLAUDE.md; do
  [ -f "$TARGET/$file" ] || continue
  lines="$(wc -l <"$TARGET/$file" | tr -d ' ')"
  [ "$lines" -lt 200 ] || long="$long $file ($lines lines)"
done
if [ -n "$long" ]; then
  report fail install.size 1 "over 200 lines:$long; move detail into docs/ and point to it"
else
  report pass install.size 1 "AGENTS.md and CLAUDE.md under 200 lines"
fi

# --- L2 current --------------------------------------------------------------

behind=""
drifted=""
owned=""
checked=0
while IFS= read -r rel; do
  case "$rel" in docs/*) ;; *) continue ;; esac
  origin="$PLUGIN_DOCS/${rel#docs/}"
  project="$TARGET/$rel"
  [ -f "$origin" ] && [ -f "$project" ] || continue
  origin_version="$(frontmatter_field "$origin" version)"
  [ -n "$origin_version" ] || continue
  checked=$((checked + 1))
  if [ -z "$(frontmatter_field "$project" origin)" ]; then
    owned="$owned $rel"
    continue
  fi
  project_version="$(frontmatter_field "$project" version)"
  if [ "$project_version" != "$origin_version" ]; then
    behind="$behind $rel (${project_version:-none} → $origin_version)"
  elif ! cmp -s "$origin" "$project"; then
    changes="$(frontmatter_field "$project" local-changes)"
    if [ -z "$changes" ] || [ "$changes" = "[]" ]; then
      drifted="$drifted $rel"
    fi
  fi
done <"$FILES_LIST"
if [ "$checked" -eq 0 ]; then
  report skip docs.version 2 "no projected docs yet (install.docs)"
  report skip docs.drift 2 "no projected docs yet (install.docs)"
else
  if [ -n "$owned" ]; then
    report fail docs.version 2 "the project's own file sits where a projection goes:$owned; move its content into the projection's sections, or rename it"
  elif [ -n "$behind" ]; then
    report fail docs.version 2 "projections behind their origin:$behind; copy the origin from the tc96 plugin docs, or list the kept rules in local-changes"
  else
    report pass docs.version 2 "$checked projections at their origin's version"
  fi
  if [ -n "$drifted" ]; then
    report fail docs.drift 2 "edited with local-changes: []:$drifted; list the changed rules in local-changes, with a decision record"
  else
    report pass docs.drift 2 "every edited projection lists its local-changes"
  fi
fi

# --- L3 tooling --------------------------------------------------------------

L3_KEYS="tool.bun tool.scripts tool.formatter tool.linter tool.githooks tool.ci tool.bdd tool.deps"
if [ ! -f "$PKG" ]; then
  report fail tool.bun 3 "no package.json: not a workspace root"
  for key in $L3_KEYS; do
    [ "$key" = tool.bun ] || report skip "$key" 3 "no package.json"
  done
else
  others=""
  for lock in package-lock.json yarn.lock pnpm-lock.yaml npm-shrinkwrap.json; do
    [ -f "$TARGET/$lock" ] && others="$others $lock"
  done
  manager="$(jq -r '.packageManager // ""' "$PKG")"
  if [ -n "$others" ]; then
    report fail tool.bun 3 "other lockfiles:$others; remove them and run bun install"
  elif [ ! -f "$TARGET/bun.lock" ] && [ ! -f "$TARGET/bun.lockb" ]; then
    report fail tool.bun 3 "no bun.lock: run bun install"
  elif [ -n "$manager" ] && [ "${manager#bun@}" = "$manager" ]; then
    report fail tool.bun 3 "packageManager is $manager: set bun@<version>"
  else
    report pass tool.bun 3 "Bun lockfile${manager:+, $manager}"
  fi

  missing=""
  for script in typecheck lint test; do
    jq -e --arg s "$script" '.scripts[$s] // empty' "$PKG" >/dev/null || missing="$missing $script"
  done
  format_check="$(jq -r '.scripts // {} | to_entries[] | select(.key | test("^(format|fmt)[:-]check$|^check:(format|fmt)$")) | .key' "$PKG" | head -1)"
  [ -n "$format_check" ] || missing="$missing format:check"
  if [ -n "$missing" ]; then
    report fail tool.scripts 3 "root scripts missing:$missing"
  else
    report pass tool.scripts 3 "typecheck, lint, test and $format_check at the root"
  fi

  # Bun reads its formatter config from .oxfmtrc.json or [fmt] in bunfig.toml, and its
  # linter config from .oxlintrc.json or [lint] in bunfig.toml; the edit hook needs them.
  bun_config() {
    [ -f "$TARGET/.ox$1rc.json" ] || [ -f "$TARGET/.ox$1rc.jsonc" ] ||
      grep -q "^\[$1\]" "$TARGET/bunfig.toml" 2>/dev/null
  }
  other_formatters() {
    find "$1" -maxdepth 1 \( -name 'biome.json' -o -name 'biome.jsonc' -o -name '.prettierrc' -o -name '.prettierrc.*' \
      -o -name 'prettier.config.*' -o -name 'dprint.json' -o -name '.dprint.json' \) 2>/dev/null |
      sed "s|^$TARGET/||" | sort
  }
  root_formatters="$(other_formatters "$TARGET" | join_lines)"
  ws_formatters=""
  while IFS= read -r ws; do
    [ -n "$ws" ] || continue
    ws_formatters="$ws_formatters $(other_formatters "$TARGET/$ws" | join_lines)"
    for file in .oxfmtrc.json .oxfmtrc.jsonc; do
      [ -f "$TARGET/$ws/$file" ] && ws_formatters="$ws_formatters $ws/$file"
    done
  done <<<"$WORKSPACES"
  ws_formatters="$(printf '%s' "$ws_formatters" | tr -s ' ' | sed 's/^ //;s/ $//')"
  root_count="$(printf '%s' "$root_formatters" | wc -w | tr -d ' ')"
  bun_fmt=0
  bun_config fmt && bun_fmt=1
  if [ -n "$ws_formatters" ]; then
    report fail tool.formatter 3 "formatter config inside a workspace: $ws_formatters; keep one at the root"
  elif [ "$root_count" -gt 1 ] || { [ "$root_count" -eq 1 ] && [ "$bun_fmt" -eq 1 ]; }; then
    [ "$bun_fmt" -eq 1 ] && root_formatters="$root_formatters, Bun's"
    report fail tool.formatter 3 "more than one formatter at the root: $root_formatters; keep one"
  elif [ "$root_count" -eq 1 ]; then
    decide tool.formatter 3 "formats with $root_formatters, not Bun's formatter"
  elif [ "$bun_fmt" -eq 1 ]; then
    report pass tool.formatter 3 "Bun's formatter, with its config"
  elif grep -qE '(^| )bun fmt( |$)' <<<"$(jq -r '.scripts // {} | .[]' "$PKG")"; then
    report fail tool.formatter 3 "bun fmt without a config: add [fmt] to bunfig.toml or .oxfmtrc.json, or the edit hook does not format"
  else
    report fail tool.formatter 3 "no formatter: add bun fmt with [fmt] in bunfig.toml, and a format:check script"
  fi

  lint="$(jq -r '.scripts.lint // ""' "$PKG")"
  if [ -z "$lint" ]; then
    report fail tool.linter 3 "no lint script"
  elif ! bun_config lint && grep -qE '(^| )(bun lint|oxlint)( |$)' <<<"$lint"; then
    report fail tool.linter 3 "lint has no config: add .oxlintrc.json or [lint] to bunfig.toml"
  elif grep -qE '(^| )bun lint( |$)' <<<"$lint"; then
    report pass tool.linter 3 "Bun's linter, with its config"
  elif grep -qE '(^| )oxlint( |$)' <<<"$lint"; then
    decide tool.linter 3 "lint runs \"$lint\": oxlint with the config bun lint reads, not bun lint itself"
  else
    decide tool.linter 3 "lint runs \"$lint\", not Bun's linter"
  fi

  manager=""
  for file in lefthook.yml lefthook.yaml .lefthook.yml .lefthook.yaml; do
    [ -f "$TARGET/$file" ] && manager="lefthook ($file)"
  done
  [ -z "$manager" ] && [ -d "$TARGET/.husky" ] && manager="husky"
  [ -z "$manager" ] && jq -e '."simple-git-hooks"' "$PKG" >/dev/null 2>&1 && manager="simple-git-hooks"
  prepare="$(jq -r '.scripts.prepare // ""' "$PKG")"
  if [ -z "$manager" ]; then
    report fail tool.githooks 3 "no git hook manager: add lefthook, installed by the prepare script"
  elif [ -z "$prepare" ]; then
    report fail tool.githooks 3 "$manager has no prepare script to install it"
  elif [ "${manager#lefthook}" = "$manager" ]; then
    decide tool.githooks 3 "git hooks by $manager, not lefthook"
  else
    report pass tool.githooks 3 "$manager, installed by prepare"
  fi

  workflows="$(find "$TARGET/.github/workflows" -maxdepth 1 \( -name '*.yml' -o -name '*.yaml' \) 2>/dev/null | sort)"
  if [ -z "$workflows" ]; then
    report fail tool.ci 3 "no CI workflow in .github/workflows"
  else
    writes="$(printf '%s\n' "$workflows" | while IFS= read -r wf; do
      grep -nE -- '(--fix|--write)( |$)' "$wf" | sed "s|^|${wf#"$TARGET"/}:|"
    done | head -3 | join_lines)"
    if ! grep -qE 'bun (run )?[a-z]' <<<"$(while IFS= read -r wf; do cat "$wf"; done <<<"$workflows")"; then
      report fail tool.ci 3 "no workflow runs a bun script"
    elif [ -n "$writes" ]; then
      report fail tool.ci 3 "CI runs a command that writes: $writes"
    else
      report pass tool.ci 3 "$(printf '%s\n' "$workflows" | wc -l | tr -d ' ') workflows run bun scripts, none with a fix flag"
    fi
  fi

  # stack/typescript/cucumber.md: cucumber-js runs under Bun only with --bun, and fails with --parallel.
  bdd="$(jq -r '.scripts.bdd // ""' "$PKG")"
  bdd_config="$(find "$TARGET" -maxdepth 1 \( -name 'cucumber.mjs' -o -name 'cucumber.js' -o -name 'cucumber.cjs' -o -name 'cucumber.json' -o -name 'cucumber.yaml' -o -name 'cucumber.yml' \) 2>/dev/null | head -1)"
  parallel="$(printf '%s\n' "$bdd" "$workflows" | while IFS= read -r item; do
    if [ -f "$item" ]; then grep -nE 'cucumber|bdd' "$item" | grep -E -- '--parallel' | sed "s|^|${item#"$TARGET"/}:|"; else grep -E -- '--parallel' <<<"$item"; fi
  done | head -1)"
  if ! jq -e '((.dependencies // {}) + (.devDependencies // {})) | has("@cucumber/cucumber")' "$PKG" >/dev/null; then
    report fail tool.bdd 3 "no @cucumber/cucumber at the root: add it, cucumber.mjs and the bdd script (stack/typescript/cucumber.md)"
  elif [ -z "$bdd_config" ]; then
    report fail tool.bdd 3 "no cucumber.mjs at the root: point paths at docs/specs/**/[!_]*.feature"
  elif [ -z "$bdd" ]; then
    report fail tool.bdd 3 "no bdd script: add \"bdd\": \"bun --bun cucumber-js\""
  elif ! grep -qE 'bun --bun cucumber-js' <<<"$bdd"; then
    report fail tool.bdd 3 "bdd runs \"$bdd\": run bun --bun cucumber-js, or steps run under Node"
  elif [ -n "$parallel" ]; then
    report fail tool.bdd 3 "cucumber-js with --parallel fails under Bun: $parallel; split with --shard"
  else
    report pass tool.bdd 3 "cucumber-js under Bun, ${bdd_config#"$TARGET"/}, bdd script"
  fi

  names=""
  while IFS= read -r ws; do
    [ -n "$ws" ] || continue
    names="$names$(jq -r '.name // empty' "$TARGET/$ws/package.json")
"
  done <<<"$WORKSPACES"
  undeclared=""
  undeclared_count=0
  while IFS= read -r ws; do
    [ -n "$ws" ] || continue
    self="$(jq -r '.name // empty' "$TARGET/$ws/package.json")"
    while IFS= read -r dep; do
      [ -n "$dep" ] && [ "$dep" != "$self" ] || continue
      grep -Fxq "$dep" <<<"$names" || continue
      if ! jq -e --arg d "$dep" '((.dependencies // {}) + (.devDependencies // {}) + (.peerDependencies // {})) | has($d)' "$TARGET/$ws/package.json" >/dev/null; then
        undeclared_count=$((undeclared_count + 1))
        [ "$undeclared_count" -le 3 ] && undeclared="$undeclared $ws→$dep"
      fi
    done < <(grep -rhoE "^[[:space:]]*((import|export)([[:space:]][^'\"]*)?|\}[^'\"]*from[[:space:]]*)['\"]@[a-z0-9._-]+/[a-z0-9._-]+" "$TARGET/$ws" \
      --include='*.ts' --include='*.tsx' --include='*.mts' --include='*.js' --include='*.jsx' --exclude-dir=node_modules --exclude-dir=dist 2>/dev/null |
      sed -E "s/.*['\"]//" | sort -u)
  done <<<"$WORKSPACES"
  if [ -z "$WORKSPACES" ]; then
    report fail tool.deps 3 "no workspaces in package.json"
  elif [ "$undeclared_count" -gt 0 ]; then
    report fail tool.deps 3 "$undeclared_count workspace imports not declared in package.json, first:$undeclared; add them as workspace:* dependencies"
  else
    report pass tool.deps 3 "every workspace import is declared"
  fi
fi

# --- L4 stack ----------------------------------------------------------------

requirements="$TARGET/docs/REQUIREMENTS.md"
if [ ! -f "$PKG" ]; then
  report skip stack.requirements 4 "no package.json"
elif [ ! -f "$requirements" ]; then
  report fail stack.requirements 4 "no docs/REQUIREMENTS.md: run bin/new-project.sh --monorepo"
else
  unnamed=""
  unnamed_count=0
  while IFS= read -r dep; do
    [ -n "$dep" ] || continue
    grep -Fxq "$dep" <<<"$names" && continue
    if ! grep -Fq "$dep" "$requirements"; then
      unnamed_count=$((unnamed_count + 1))
      [ "$unnamed_count" -le 5 ] && unnamed="$unnamed $dep"
    fi
  done < <(jq -r '(.dependencies // {}) + (.devDependencies // {}) + (.catalog // {}) + ((.workspaces | if type == "object" then .catalog else {} end) // {}) | keys[]' "$PKG" | sort -u)
  if grep -q '^Status: draft' "$requirements"; then
    report fail stack.requirements 4 "docs/REQUIREMENTS.md is a draft: write the versions this project runs on"
  elif [ "$unnamed_count" -gt 0 ]; then
    report fail stack.requirements 4 "$unnamed_count root dependencies not in docs/REQUIREMENTS.md, first:$unnamed"
  else
    report pass stack.requirements 4 "docs/REQUIREMENTS.md names every root dependency"
  fi
fi

if [ -f "$PKG" ]; then
  deps="$(all_dependency_names)"
  skills=""
  has() { grep -Eq "$1" <<<"$deps"; }
  has '^react$' && skills="$skills react-review"
  has '^@tanstack/react-(query|router)$' && skills="$skills tanstack-review"
  has '^zod$' && skills="$skills zod"
  has '^drizzle-orm$' && skills="$skills drizzle-query drizzle-schema"
  has '^elysia$' && skills="$skills elysia"
  if [ -n "$skills" ]; then
    judge stack.review 4 "run in review mode:$skills"
  else
    report skip stack.review 4 "no library with a review skill"
  fi
else
  report skip stack.review 4 "no package.json"
fi

# --- L5 architecture ---------------------------------------------------------

structure="$TARGET/docs/STRUCTURE.md"
if [ ! -f "$PKG" ]; then
  report skip arch.structure 5 "no package.json"
elif [ ! -f "$structure" ]; then
  report fail arch.structure 5 "no docs/STRUCTURE.md: run bin/new-project.sh --monorepo"
else
  absent=""
  while IFS= read -r ws; do
    [ -n "$ws" ] || continue
    grep -Fq "\`$ws\`" "$structure" || absent="$absent $ws"
  done <<<"$WORKSPACES"
  if grep -q '<scope>' "$structure"; then
    report fail arch.structure 5 "docs/STRUCTURE.md still has <scope>: write this repository's packages"
  elif [ -n "$absent" ]; then
    report fail arch.structure 5 "workspaces not in docs/STRUCTURE.md:$absent"
  else
    report pass arch.structure 5 "docs/STRUCTURE.md names every workspace"
  fi
fi

catalog="$TARGET/docs/capabilities/README.md"
cores="$(find "$TARGET/packages/core" -mindepth 2 -maxdepth 2 -name package.json 2>/dev/null | sed "s|^$TARGET/packages/core/||;s|/package.json$||" | sort)"
if [ ! -f "$PKG" ]; then
  report skip arch.catalog 5 "no package.json"
elif [ -z "$cores" ]; then
  report fail arch.catalog 5 "no packages/core/<c>: the capability layer is missing (ARCH-01); run mono-review"
elif [ ! -f "$catalog" ]; then
  report fail arch.catalog 5 "no docs/capabilities/README.md: run bin/new-project.sh --capability=$(printf '%s' "$cores" | tr '\n' ',' | sed 's/,$//')"
else
  absent=""
  for c in $cores; do
    if ! grep -Fq "packages/core/$c\`" "$catalog" || [ ! -f "$TARGET/docs/capabilities/$c.md" ]; then
      absent="$absent $c"
    fi
  done
  if [ -n "$absent" ]; then
    report fail arch.catalog 5 "capabilities not catalogued:$absent; run bin/new-project.sh --capability=$(printf '%s' "$absent" | sed 's/^ //' | tr ' ' ',')"
  else
    report pass arch.catalog 5 "every packages/core/<c> is in the catalog with its doc"
  fi
fi

if [ -f "$PKG" ]; then
  judge arch.review 5 "run mono-review on the whole repository"
else
  report skip arch.review 5 "no package.json"
fi

# --- L6 enforced -------------------------------------------------------------

architecture="$TARGET/ARCHITECTURE.md"
if [ ! -f "$architecture" ]; then
  report fail enforce.table 6 "no ARCHITECTURE.md: run bin/new-project.sh --monorepo"
else
  rows="$(awk '/^## Enforcement/ { on = 1; next } /^## / { on = 0 } on && /^\| / && !/^\| *Rule *\|/ && !/^\|[-| ]+\|$/' "$architecture")"
  if [ -z "$rows" ] || grep -q '\.\.\.' <<<"$rows"; then
    report fail enforce.table 6 "ARCHITECTURE.md, Enforcement, has no real row: list each import check and its command"
  else
    report pass enforce.table 6 "$(printf '%s\n' "$rows" | wc -l | tr -d ' ') enforcement rows in ARCHITECTURE.md"
  fi
fi
if [ -f "$PKG" ]; then
  judge enforce.planted 6 "plant a wrong import on a branch; CI must fail"
else
  report skip enforce.planted 6 "no package.json"
fi

# --- summary -----------------------------------------------------------------

LEVEL_NAMES="Harness Installed Current Tooling Stack Architecture Enforced"
reached=0
next=""
for level in 1 2 3 4 5 6; do
  blocking="$(printf '%s' "$RESULTS" | awk -v l="$level" '$3 == l && ($1 == "fail" || $1 == "decide" || $1 == "judge")' | head -1)"
  if [ -n "$blocking" ]; then
    next="$blocking"
    break
  fi
  reached="$level"
done
name="$(echo "$LEVEL_NAMES" | cut -d' ' -f$((reached + 1)))"
counts="$(printf '%s' "$RESULTS" | awk '{ n[$1]++ } END { printf "pass %d, fail %d, decide %d, judge %d, skip %d", n["pass"], n["fail"], n["decide"], n["judge"], n["skip"] }')"

echo
echo "Level: L$reached ($name)"
echo "Checks: $counts"
if [ -n "$next" ]; then
  echo "Next: $(printf '%s' "$next" | awk '{ s = $1; k = $2; $1 = $2 = $3 = ""; sub(/^ +/, ""); print k " (" s ") — " $0 }')"
else
  echo "Next: none"
fi
