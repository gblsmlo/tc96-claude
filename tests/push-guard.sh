#!/usr/bin/env bash
# Proves hooks/block-push-default.py on a git repository built in a temporary directory: which
# pushes and merges it denies (GH-10, GH-13, GH-07), which it lets through, and that the
# plugin's hooks.json wires it for every session.
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOKS="$REPO_DIR/plugins/tc96/hooks"
PASSED=0; FAILED=0
started=$(date +%s)

ok()  { printf 'ok       push-guard: %s\n' "$1"; PASSED=$((PASSED + 1)); }
bad() { printf 'fail     push-guard: %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/           /'; FAILED=$((FAILED + 1)); }
report() {
  printf 'push-guard: %d passed, %d failed in %ds\n' "$PASSED" "$FAILED" "$(( $(date +%s) - started ))"
  [ "$FAILED" -eq 0 ]
}

FIX="$(mktemp -d)"
trap 'rm -rf "$FIX"' EXIT
P="$FIX/project"
mkdir -p "$P"
git init -q --bare "$FIX/remote.git"
(cd "$P" && git init -q -b main && echo a > a.txt && git add -A && git -c user.name=t -c user.email=t@t commit -qm init &&
  git remote add origin "$FIX/remote.git" && git push -q -u origin main 2>/dev/null) || { bad "fixture: git init failed"; report; exit 1; }

guard() {  # command
  jq -n --arg c "$1" --arg d "$P" '{tool_name: "Bash", tool_input: {command: $c}, cwd: $d}' |
    python3 -I "$HOOKS/block-push-default.py"
}
denied() {  # name, rule, command
  local out; out=$(guard "$3")
  if [ "$(jq -r '.hookSpecificOutput.permissionDecision // empty' <<<"$out" 2>/dev/null)" = deny ] &&
     [[ "$(jq -r '.hookSpecificOutput.permissionDecisionReason' <<<"$out")" == "Blocked: "*"Rule $2 "*"Fix: "* ]]; then ok "$1"
  else bad "$1" "command: $3"$'\n'"output: $out"; fi
}
allowed() {  # name, command
  local out; out=$(guard "$2")
  if [ -z "$out" ]; then ok "$1"; else bad "$1" "command: $2"$'\n'"output: $out"; fi
}

# On main.
denied  "on main: a push to main by name is denied"            GH-10 'git push origin main'
denied  "on main: a push with no refspec is denied"            GH-10 'git push'
denied  "on main: a push of HEAD is denied"                    GH-10 'git push origin HEAD'
denied  "on main: a push after another command is denied"      GH-10 'git status && git push'
allowed "on main: a push of another branch by name passes"     'git push origin feat/x'

(cd "$P" && git switch -q -c feat/x)
allowed "on a feature branch: its first push passes"           'git push -u origin feat/x'
allowed "on a feature branch: a push with no refspec passes"   'git push'
allowed "on a feature branch: a push of HEAD passes"           'git push origin HEAD'
denied  "on a feature branch: a push to main by name is denied"        GH-10 'git push origin main'
denied  "on a feature branch: HEAD:main is denied"                     GH-10 'git push origin HEAD:main'
denied  "on a feature branch: a refs/heads/master destination is denied" GH-10 'git push origin feat/x:refs/heads/master'
denied  "on a feature branch: deleting main is denied"                 GH-10 'git push origin :main'
denied  "on a feature branch: --all is denied"                         GH-10 'git push --all origin'
denied  "on a feature branch: --mirror is denied"                      GH-10 'git push --mirror'
denied  "git -C to a checkout on main is denied"                       GH-10 "git -C $P push origin HEAD:main"

denied  "a forced push of a feature branch is denied (--force)"        GH-13 'git push --force origin feat/x'
denied  "a forced push is denied after the refspec"                    GH-13 'git push origin feat/x --force'
denied  "a forced push is denied (-f)"                                 GH-13 'git push -f'
denied  "a forced push is denied inside grouped flags (-uf)"           GH-13 'git push -uf origin feat/x'
denied  "a forced push is denied (+refspec)"                           GH-13 'git push origin +feat/x'
allowed "--force-with-lease passes"                                    'git push --force-with-lease origin feat/x'
allowed "a tag push passes"                                            'git push origin v1.0.0'
allowed "a command that only mentions push passes"                     'git log --grep "push to main"'

# A feature branch configured to push to main: no refspec still reaches main.
(cd "$P" && git config push.default upstream && git branch -q --set-upstream-to=origin/main)
denied  "a branch whose push destination is main is denied with no refspec" GH-10 'git push'
(cd "$P" && git config --unset push.default && git branch -q --unset-upstream)

denied  "gh pr merge --admin is denied"                                GH-07 'gh pr merge 12 --squash --admin'
allowed "gh pr merge without --admin passes"                           'gh pr merge 12 --squash --delete-branch'
allowed "gh pr merge --auto passes"                                    'gh pr merge 12 --auto --squash'

# The plugin wires the guard for every session, from one copy of the script.
wired=$(jq -r '[.hooks.PreToolUse[] | select(.matcher == "Bash") | .hooks[] | select(.command | test("hooks/block-push-default.py")) | .if] | sort | join(" ")' "$HOOKS/hooks.json")
if [ "$wired" = 'Bash(gh *--admin*) Bash(git *push*)' ]; then ok "hooks.json runs the guard on every git push and every gh --admin"
else bad "hooks.json runs the guard on every git push and every gh --admin" "$wired"; fi
copies=$(find "$REPO_DIR/plugins" "$REPO_DIR/home" "$REPO_DIR/templates" -name 'block-push-default.py' | wc -l | tr -d ' ')
if [ "$copies" = 1 ]; then ok "the guard has one copy"; else bad "the guard has one copy" "$copies copies"; fi

# A project made from the templates denies a forced push and --admin in its settings too.
settings="$REPO_DIR/templates/base/.claude/settings.json"
if jq -e '.permissions.deny as $d | ["Bash(git push --force *)", "Bash(git push * --force)", "Bash(git push -f *)", "Bash(gh pr merge * --admin*)"] | all(. as $r | $d | index($r))' "$settings" >/dev/null; then
  ok "the project template denies a forced push and --admin"
else bad "the project template denies a forced push and --admin" "$(jq -c '.permissions.deny' "$settings")"; fi
if jq -e '.permissions.deny | map(select(test("force-with-lease") or . == "Bash(git push*)" or . == "Bash(git push *)")) | length == 0' "$settings" >/dev/null; then
  ok "the project template leaves a plain push and --force-with-lease alone"
else bad "the project template leaves a plain push and --force-with-lease alone"; fi

report
