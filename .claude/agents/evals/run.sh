#!/usr/bin/env bash
# Usage: run.sh <case-dir> <workdir>. Runs one agent eval case; graders are judged afterwards by a separate agent.
# `claude plugin eval` targets skills and plugins, not agents, so agent cases run here.
set -euo pipefail
CASE="$(cd "$1" && pwd)"
WORK="$2"
AGENT="$(sed -n 's/^agent: //p' "$CASE/case.yaml")"
MAX_TURNS="$(sed -n 's/^max_turns: //p' "$CASE/case.yaml")"
# ~/.claude links into this pack, so the agent needs the real path to read the model and the skills.
PACK_CLAUDE="$(cd "$(dirname "$0")/../.." && pwd -P)"
SKILLS="$HOME/.claude/skills"
# A builder case names the commands its repository gates need: `bash_allow: bun bunx`.
EXTRA=(); for c in $(sed -n 's/^bash_allow: //p' "$CASE/case.yaml"); do EXTRA+=("Bash($c:*)"); done

"$CASE/scaffold.sh" "$WORK"
REPO="$WORK/repo"; RUN="$WORK/run"
PROMPT="$(sed -e "s#{{RUN}}#$RUN#g" -e "s#{{REPO}}#$REPO#g" "$CASE/prompt.md")"

cd "$REPO"
claude -p "$PROMPT" \
  --agent "$AGENT" \
  --max-turns "$MAX_TURNS" \
  --output-format stream-json --verbose \
  --permission-mode acceptEdits \
  --add-dir "$RUN" "$HOME/.claude" "$PACK_CLAUDE" \
  --allowedTools Read Grep Glob Write Edit Skill \
    "Bash(git:*)" "Bash(rg:*)" "Bash(grep:*)" "Bash(ls:*)" "Bash(cat:*)" "Bash(head:*)" "Bash(tail:*)" \
    "Bash(sed:*)" "Bash(awk:*)" "Bash(wc:*)" "Bash(find:*)" "Bash(jq:*)" "Bash(sort:*)" "Bash(uniq:*)" \
    "Bash(cut:*)" "Bash(tr:*)" "Bash(diff:*)" "Bash(echo:*)" "Bash(printf:*)" "Bash(test:*)" "Bash(cd:*)" \
    "Bash(python3:*)" "Bash(bash $SKILLS/react-structure/scripts/import-probes.sh:*)" \
    "Bash(bash $PACK_CLAUDE/skills/react-structure/scripts/import-probes.sh:*)" \
    ${EXTRA[@]+"${EXTRA[@]}"} \
  > "$WORK/transcript.jsonl" 2> "$WORK/stderr.log" || echo "claude exited $?" >> "$WORK/stderr.log"

git -C "$REPO" status --porcelain > "$WORK/repo-changes.txt"
ls "$RUN" > "$WORK/run-files.txt"
echo "done: $WORK"
