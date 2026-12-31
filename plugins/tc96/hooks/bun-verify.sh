#!/usr/bin/env bash
# Stop hook, the scope layer of the task-end point: before Claude finishes, type check and test
# the changed packages and their direct dependents in a Bun + TypeScript project.
# Rules: TOOL-12 (the scope layer of type checking), TEST-08 (the local scope), TEST-10 (the
# project's own command for it), TEST-11 (a recorded pass on the same code is reused), TOOL-02
# (the project's scripts), TOOL-10 (silent when it passes, the command to rerun when it fails).
#
#   - The project is the root of the git repository holding the session's folder, or that
#     folder when it is not in a repository or the root has no package.json.
#   - Silent exit when: no code or config file edited in this session (no mark from
#     bun-format.sh); no package.json in the project; not a Bun project (no bun.lock,
#     bun.lockb or bunfig.toml); no bun; no TypeScript file; or the code and config unchanged
#     since the last pass.
#   - Silent exit while a delivery is open in this worktree (check-record.py delivery open) and
#     its last commit is not pushed: the delivery runs its own checks at each task and at the end
#     of the build. Once it is pushed or closed, this hook checks the code like any other session.
#   - A root package.json with a `test:changed` script -> that script, once, from the root,
#     through check-record.py: a pass recorded on the same code is reused. The scope is the
#     script's. Without it, the next three points.
#   - Workspace monorepo -> the packages the branch touched (diff against the merge base with
#     origin/HEAD, or, without origin/HEAD, against the commit of the session's first edit;
#     plus untracked files) and every workspace package whose package.json declares one of them
#     directly with a `workspace:` version. A changed config file outside every package (JSON,
#     TOML, the lockfile, a *.config.* or .*rc file) adds no package: the log and the report
#     name it as left to CI.
#   - Single package -> the root.
#   - Per package: typecheck with its `typecheck` script, else `bun check` (Bun 1.5+) when a
#     tsconfig.json sits in the package or at the project root; tests, when it has a test file
#     (Bun's names: *.test.*, *_test.*, *.spec.*, *_spec.*), with its `test` script, else
#     `bun test`.
#   - Checks pass -> exit 0 silently; the same code is never checked twice.
#   - The recorder did not run test:changed because another check holds the machine (75), or stopped
#     it at the memory limit (137): the code was not judged, so the stop is allowed with a message to
#     the person, and the next stop checks again.
#   - Checks fail -> block the stop with the output and the commands to rerun, so Claude fixes
#     it first. At most MAX_FAILS blocks per project per session, then the stop is allowed (a
#     failure Claude cannot fix must not loop forever).
#
# Wired in the plugin's hooks.json, whose timeout bounds the whole run; the per-command limits
# below apply only where `timeout` or `gtimeout` exists (not on a stock macOS).
# Debug: BUN_VERIFY_LOG=/path appends one line per run.
set -uo pipefail
MAX_FAILS="${BUN_VERIFY_MAX_FAILS:-3}"
log() { [ -n "${BUN_VERIFY_LOG:-}" ] && printf '%s\t%s\n' "$(date +%T)" "$*" >> "$BUN_VERIFY_LOG"; return 0; }
if command -v timeout >/dev/null 2>&1; then to() { timeout -k 10 "$@"; }
elif command -v gtimeout >/dev/null 2>&1; then to() { gtimeout -k 10 "$@"; }
else to() { shift; "$@"; }; fi
if command -v sha256sum >/dev/null 2>&1; then SHA=(sha256sum); else SHA=(shasum -a 256); fi
sha() { "${SHA[@]}"; }

input=$(cat)
cwd=$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null); cwd=${cwd:-$PWD}
session=$(jq -r '.session_id // "nosession"' <<<"$input" 2>/dev/null)
active=$(jq -r '.stop_hook_active // false' <<<"$input" 2>/dev/null)
cd "$cwd" 2>/dev/null || exit 0
top=$(git rev-parse --show-toplevel 2>/dev/null)
if [ -n "$top" ] && [ -f "$top/package.json" ]; then cd "$top" || exit 0; fi

state_dir="${TMPDIR:-/tmp}/claude-bun-verify"
mark="$state_dir/edited-$(printf '%s' "$session" | sha | cut -c1-32)"
[ -f "$mark" ] || { log "skip: no code or config edit in this session"; exit 0; }
[ -f package.json ] || { log "skip: no package.json in $cwd"; exit 0; }
[ -e bun.lock ] || [ -e bun.lockb ] || [ -e bunfig.toml ] || { log "skip: not a Bun project"; exit 0; }
command -v bun >/dev/null 2>&1 || { log "skip: no bun"; exit 0; }
record="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/check-record.py"
command -v python3 >/dev/null 2>&1 || record=""
if [ -n "$record" ] && why=$(python3 -I "$record" delivery deferring 2>/dev/null); then log "skip: $why"; exit 0; fi

prune=(-not -path '*/node_modules/*' -not -path './.git/*' -not -path './.claude/*')
[ -n "$(find . -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.mts' -o -name '*.cts' \) "${prune[@]}" 2>/dev/null | head -1)" ] ||
  { log "skip: no TypeScript file"; exit 0; }
# What "the code" is for this hook: sources and the config that decides how they are checked.
files=$(find . -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.mts' -o -name '*.cts' -o -name '*.js' -o -name '*.jsx' \
  -o -name '*.mjs' -o -name '*.cjs' -o -name '*.json' -o -name '*.jsonc' -o -name '*.toml' -o -name 'bun.lock' \) "${prune[@]}" 2>/dev/null | sort)
hash=$(printf '%s\n' "$files" | tr '\n' '\0' | xargs -0 "${SHA[@]}" 2>/dev/null | sha | cut -c1-32)

key=$(printf '%s|%s' "$session" "$PWD" | sha | cut -c1-32)
state="$state_dir/$key"
if ! mkdir -p "$state_dir" 2>/dev/null || ! touch "$state" 2>/dev/null; then
  # No writable state: fall back to Claude Code's own loop guard.
  [ "$active" = "true" ] && { log "skip: no state, stop_hook_active"; exit 0; }
  state=""
fi
read_state() { [ -n "$state" ] && sed -n "s/^$1=//p" "$state" | tail -1; }
write_state() { [ -n "$state" ] && { grep -v "^$1=" "$state" > "$state.tmp" 2>/dev/null; echo "$1=$2" >> "$state.tmp"; mv "$state.tmp" "$state"; }; return 0; }

[ "$(read_state passed)" = "$hash" ] && { log "skip: unchanged since last pass"; exit 0; }

# The workspace packages as "dir<TAB>name<TAB>workspace deps", the root left out.
workspace_packages() {
  { git ls-files; git ls-files --others --exclude-standard; } 2>/dev/null |
    grep -E '(^|/)package\.json$' | grep -v node_modules | grep -v '^package\.json$' | sort -u |
    while IFS= read -r pj; do
      jq -r --arg d "$(dirname "$pj")" '[$d, (.name // ""),
        ([(.dependencies // {}), (.devDependencies // {}), (.peerDependencies // {})] | add
          | to_entries | map(select(.value | tostring | startswith("workspace:"))) | map(.key) | join(" "))] | @tsv' "$pj" 2>/dev/null
    done
}
with_direct_dependents() {  # seeds file, packages file
  awk -F '\t' '
    FILENAME == ARGV[1] { if ($1 != "") seed[$1] = 1; next }
    { k++; dir[k] = $1; name[k] = $2; deps[k] = " " $3 " " }
    END {
      for (i = 1; i <= k; i++) if (dir[i] in seed) names[name[i]] = 1
      for (d in seed) print d
      for (i = 1; i <= k; i++) {
        if (dir[i] in seed) continue
        for (n in names) if (n != "" && index(deps[i], " " n " ")) { print dir[i]; break }
      }
    }' "$1" "$2" | sort
}

scope="."; left_to_ci=""; delegated=0
if jq -e '.scripts["test:changed"]' package.json >/dev/null 2>&1; then
  delegated=1; scope="test:changed"
elif jq -e '.workspaces' package.json >/dev/null 2>&1 && git rev-parse --git-dir >/dev/null 2>&1; then
  base=$(git merge-base HEAD origin/HEAD 2>/dev/null)
  [ -n "$base" ] || base=$(awk -F '\t' -v t="$PWD" '$1 == t { print $2; exit }' "$mark")
  [ -n "$base" ] || base=$(git rev-parse HEAD 2>/dev/null)
  changed=$( { git diff --name-only "$base" 2>/dev/null; git ls-files --others --exclude-standard 2>/dev/null; } | sort -u)
  seeds=$(mktemp); pkgs=$(mktemp); outside=$(mktemp)
  printf '%s\n' "$changed" | while IFS= read -r f; do
    [ -n "$f" ] || continue
    d=$(dirname "$f"); found=""
    while [ "$d" != . ] && [ "$d" != / ]; do [ -f "$d/package.json" ] && { found=$d; break; }; d=$(dirname "$d"); done
    if [ -n "$found" ]; then printf '%s\n' "$found"
    else
      case "$(basename "$f")" in
        *.json|*.jsonc|*.toml|bun.lock|bun.lockb|*.config.*|.*rc|.*rc.*) printf '%s\n' "$f" >> "$outside" ;;
      esac
    fi
  done | sort -u > "$seeds"
  workspace_packages > "$pkgs"
  left_to_ci=$(paste -sd ' ' "$outside")
  if [ -s "$seeds" ]; then scope=$(with_direct_dependents "$seeds" "$pkgs"); else scope=""; fi
  rm -f "$seeds" "$pkgs" "$outside"
  [ -n "$scope" ] || { log "skip: no workspace package changed${left_to_ci:+; left to CI: $left_to_ci}"; exit 0; }
fi

typecheck_cmd() {  # dir
  if jq -e '.scripts.typecheck' "$1/package.json" >/dev/null 2>&1; then echo "bun run typecheck"
  elif { [ -f "$1/tsconfig.json" ] || [ -f tsconfig.json ]; } && grep -q '^Usage: bun check' <<<"$(bun check --help 2>&1)"; then echo "bun check --no-script --no-pretty"
  fi
}
test_cmd() {  # dir
  if jq -e '.scripts.test' "$1/package.json" >/dev/null 2>&1; then echo "bun run test"; else echo "bun test"; fi
}
has_tests() { [ -n "$(find "$1" -type f \( -name '*.test.*' -o -name '*_test.*' -o -name '*.spec.*' -o -name '*_spec.*' \) -not -name '*.snap' -not -path '*/node_modules/*' 2>/dev/null | head -1)" ]; }

# A task runner prints failures between the output of the tasks that passed and a summary at the
# end: a long output keeps its first 35 diagnostics and its last 25 lines.
excerpt() {
  sed $'s/\x1b\\[[0-9;]*m//g' | awk '
    { line[NR] = substr($0, 1, 240) }
    END {
      tail = NR > 60 ? NR - 25 : 0
      for (i = 1; i <= tail && kept < 35; i++) {
        l = line[i]
        if (l !~ /\(fail\)|[Ee]rror|Expected|Received|[1-9][0-9]* fail/ || l ~ /\(pass\)|(^|[^0-9])0 (fail|error)/) continue
        print l; kept++
      }
      if (tail) print "[...]"
      for (i = tail + 1; i <= NR; i++) print line[i]
    }'
}

tsc_ok=1; test_ok=1; tsc_out=""; test_out=""
if [ "$delegated" = 1 ]; then
  if [ -n "$record" ]; then out=$(TC96_CHECK_WAIT="${TC96_CHECK_WAIT:-40}" python3 -I "$record" --timeout 800 -- bun run test:changed </dev/null 2>&1); status=$?
  else out=$(to 800 bun run test:changed </dev/null 2>&1); status=$?; fi
  if [ "$status" = 75 ] || [ "$status" = 137 ]; then
    log "not checked: exit $status"
    jq -n --arg d "$(printf '%s\n' "$out" | grep '^check-record: \(`\|stopped\)' | tail -1)" \
      '{systemMessage: ("The changed code was not checked before this stop; the next stop checks it again. " + $d)}'
    exit 0
  fi
  if [ "$status" != 0 ]; then
    tsc_ok=0; test_ok=0
    test_out="\$ bun run test:changed"$'\n'"$(printf '%s\n' "$out" | excerpt)"$'\n'
    [ "$status" = 124 ] && test_out+="stopped at the limit of 800 s"$'\n'
  fi
else
  while IFS= read -r pkg; do
    cmd=$(typecheck_cmd "$pkg")
    # shellcheck disable=SC2086 # cmd is one of the fixed commands above, split on purpose
    if [ -n "$cmd" ] && ! out=$(cd "$pkg" && to 120 $cmd 2>&1); then
      tsc_ok=0; tsc_out+="\$ (cd $pkg && $cmd)"$'\n'"$(printf '%s\n' "$out" | head -20)"$'\n'
    fi
    if has_tests "$pkg"; then
      cmd=$(test_cmd "$pkg")
      # shellcheck disable=SC2086
      if ! out=$(cd "$pkg" && to 300 $cmd 2>&1); then
        test_ok=0; test_out+="\$ (cd $pkg && $cmd)"$'\n'"$(printf '%s\n' "$out" | grep -E '\(fail\)|error|Error|expect|[0-9]+ (pass|fail)$' | head -20)"$'\n'
      fi
    fi
  done <<<"$scope"
fi
log "ran: tsc_ok=$tsc_ok test_ok=$test_ok scope=$(printf '%s' "$scope" | tr '\n' ' ') left_to_ci=$left_to_ci $PWD"

if [ "$tsc_ok" = 1 ] && [ "$test_ok" = 1 ]; then
  write_state passed "$hash"; write_state fails 0
  exit 0
fi

fails=$(( $(read_state fails || echo 0) + 0 + 1 ))
write_state fails "$fails"
if [ -n "$state" ] && [ "$fails" -gt "$MAX_FAILS" ]; then
  log "allow: $fails consecutive failures"; exit 0
fi
detail=""; rules=""
[ "$tsc_ok" = 0 ] && { detail+="${tsc_out:+$'\n'$tsc_out}"; rules="TOOL-12 (docs/foundations/tooling.md)"; }
[ "$test_ok" = 0 ] && { detail+=$'\n'"$test_out"; rules="${rules:+$rules, }TEST-08 (docs/foundations/testing.md)"; }
scope_line=$(printf '%s' "$scope" | tr '\n' ' ' | sed 's/ $//')
[ -n "$left_to_ci" ] && scope_line="$scope_line; left to CI: $left_to_ci"
jq -n --arg s "$scope_line" --arg r "$rules" --arg d "$detail" --arg n "$fails" --arg m "$MAX_FAILS" '{
  decision: "block",
  reason: ("Blocked: the checks of the changed packages and their direct dependents failed (attempt \($n) of \($m); scope: \($s)). Rule \($r). Fix: correct them and rerun the commands below, or say in your reply why they cannot pass.\n" + $d)
}'
exit 0
