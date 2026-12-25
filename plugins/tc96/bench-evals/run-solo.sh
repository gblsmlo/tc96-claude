#!/usr/bin/env bash
# Runs one fullstack-solo bench case as a real session: scaffolds the project, sends prompt.md,
# then each file of turns/ as the person's next message, and runs the case's check.sh.
# Usage: run-solo.sh <case> [plugin dir]. Results: $SOLO_BENCH_OUT, or a new temporary folder.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
name=${1:?usage: run-solo.sh <case> [plugin dir]}
plugin=${2:-"$(cd "$here/.." && pwd)"}
case_dir="$here/$name"
[ -f "$case_dir/prompt.md" ] || { echo "no such case: $name" >&2; exit 2; }
out="${SOLO_BENCH_OUT:-$(mktemp -d)}/$name"
proj="$out/project"; res="$out/results"
mkdir -p "$proj" "$res"
(cd "$proj" && bash "$case_dir/place-files.sh") > "$res/scaffold.log" 2>&1 || { echo "scaffold failed: $res/scaffold.log" >&2; exit 1; }
export BUN_VERIFY_LOG="$res/stop-hook.log"
# The agent keeps its lessons in the person's own memory folder, and a bench run can add one.
memory="$HOME/.claude/agent-memory/tc96-fullstack-solo"
if [ -d "$memory" ]; then cp -R "$memory" "$res/memory-before"; fi
tools="Read,Write,Edit,Glob,Grep,Skill,Agent,Bash"
# The request is the first paragraph of the body of prompt.md.
prompt=$(awk 'f == 2 && NF { p = 1 } f == 2 && p && !NF { exit } f == 2 && p { print } /^---$/ { f++ }' "$case_dir/prompt.md")
turn() {  # number, message, resume arguments...
  local n=$1 message=$2; shift 2
  (cd "$proj" && claude -p "$message" "$@" --agent tc96:fullstack-solo --plugin-dir "$plugin" --allowedTools "$tools" --output-format json > "$res/turn$n.json" 2> "$res/turn$n.err")
  jq -r '"turn '"$n"': \(.duration_ms / 60000 | . * 10 | round / 10) min, $\(.total_cost_usd * 100 | round / 100) so far, \(.num_turns) steps"' "$res/turn$n.json"
}
turn 1 "$prompt"
session=$(jq -r '.session_id' "$res/turn1.json")
n=2
while [ -f "$case_dir/turns/$n.md" ]; do
  turn "$n" "$(cat "$case_dir/turns/$n.md")" --resume "$session"
  n=$((n + 1))
done
# A resumed session reports its cost so far, so the last turn holds the total.
jq -s -r '"total: \(map(.duration_ms) | add / 60000 | . * 10 | round / 10) min, $\(map(.total_cost_usd) | max * 100 | round / 100)"' "$res"/turn*.json
if [ -d "$res/memory-before" ] && ! diff -rq "$res/memory-before" "$memory" > "$res/memory.diff"; then
  echo "the agent's memory changed during the run (another session may have written it), review it (copy from before the run: $res/memory-before):"
  sed 's/^/  /' "$res/memory.diff"
fi
echo "project: $proj"
echo "results: $res"
if [ -x "$case_dir/check.sh" ]; then "$case_dir/check.sh" "$proj" "$res" "$plugin"; fi
