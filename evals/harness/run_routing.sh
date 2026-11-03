#!/usr/bin/env bash
# Routing eval: for each prompt in routing_cases.tsv, which subagent does Claude pick?
# A PreToolUse hook records the Agent call and blocks it, so no subagent actually runs.
# Cases: id <TAB> expected agent <TAB> prompt [<TAB> fixture dir under evals/, default: fixture]
# Usage: bash evals/harness/run_routing.sh [case-id ...]      (cost: ~US$0.20 per case)
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
W=$(new_workdir routing)
for fx in $(awk -F'\t' '{print ($4 == "" ? "fixture" : $4)}' "$HARNESS/routing_cases.tsv" | sort -u); do
  bash "$EVALS/$fx/setup.sh" "$W/$fx" >/dev/null || exit 1
done

cat > "$W/route_hook.sh" <<'SH'
#!/usr/bin/env bash
python3 -I -c 'import json,sys,os; d=json.load(sys.stdin); open(os.environ["ROUTE_LOG"],"a").write(json.dumps({"subagent_type": d["tool_input"].get("subagent_type")})+"\n")'
echo "Delegation recorded by the evaluation harness. Do not retry or call another agent; reply in one line saying which agent you chose." >&2
exit 2
SH
chmod +x "$W/route_hook.sh"
printf '{ "hooks": { "PreToolUse": [ { "matcher": "Agent", "hooks": [ { "type": "command", "command": "%s" } ] } ] } }\n' \
  "$W/route_hook.sh" > "$W/route_settings.json"

while IFS=$'\t' read -r id expect prompt fx; do
  selected "$id" "$@" || continue
  ( cd "$W/${fx:-fixture}" && ROUTE_LOG="$W/$id.route" timeout 300 claude -p "$prompt" \
      --settings "$W/route_settings.json" --max-turns 6 --max-budget-usd 1 \
      --output-format json --no-session-persistence < /dev/null > "$W/$id.json" 2> "$W/$id.err" ) &
done < "$HARNESS/routing_cases.tsv"
wait

pass=0; total=0
while IFS=$'\t' read -r id expect prompt fx; do
  selected "$id" "$@" || continue
  got=$(python3 -I -c 'import json,sys; print(",".join(json.loads(l)["subagent_type"] or "?" for l in open(sys.argv[1])))' "$W/$id.route" 2>/dev/null)
  got=${got:-(none)}; first=${got%%,*}; total=$((total+1))
  [ "$first" = "$expect" ] && { v=PASS; pass=$((pass+1)); } || v=FAIL
  cost=$(python3 -I -c 'import json,sys; print(round(json.load(open(sys.argv[1])).get("total_cost_usd",0),3))' "$W/$id.json" 2>/dev/null)
  printf '%s\t%s\t%-12s\texpected=%s\tgot=%s\t$%s\n' "$v" "$id" "${fx:-fixture}" "$expect" "$got" "$cost"
done < "$HARNESS/routing_cases.tsv"
echo "routing: $pass/$total   (work dir: $W)"
[ "$pass" -eq "$total" ]
