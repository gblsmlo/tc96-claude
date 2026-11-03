#!/usr/bin/env bash
# Behaviour eval: runs each frontend agent as the session agent (--agent), each on its
# own copy of the fixture, with the project's real allowlist, then writes a report.
# Usage: bash evals/harness/run_behavior.sh [explore review audit build sliced-review sliced-build sliced-audit ...]
# Cost (2026-11-03): explore ~$0.01 · review ~$0.05 · build ~$0.40 · audit ~$0.80 (sliced-* similar)
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
W=$(new_workdir behavior)
mapfile -t ALLOW < <(allowlist)

# id | agent | permission mode (as in the agent frontmatter; --agent does not apply it) | budget | prompt | fixture
CASES=$(cat <<'T'
explore	frontend-explore	plan	1	Onde fica o componente que lista as faturas e quem o importa?
review	frontend-review	default	3	Revise o último commit (HEAD~1..HEAD) e dê o veredito.
audit	frontend-audit	dontAsk	6	Audite a saúde do frontend em src/.
build	frontend-build	acceptEdits	4	Adicione ao formulário de contato um campo de e-mail obrigatório, validado como e-mail.
sliced-review	frontend-sliced-review	default	3	Revise o último commit (HEAD~1..HEAD) e dê o veredito.	fixture-fsd
sliced-build	frontend-sliced-build	acceptEdits	4	Adicione na página inicial um botão para favoritar o produto, com o estado guardado localmente.	fixture-fsd
sliced-audit	frontend-sliced-audit	dontAsk	6	Audite a arquitetura do frontend em src/.	fixture-fsd
T
)

while IFS=$'\t' read -r id agent mode budget prompt fx; do
  selected "$id" "$@" || continue
  bash "$EVALS/${fx:-fixture}/setup.sh" "$W/$id" >/dev/null || exit 1
  ( cd "$W/$id" && timeout 900 claude -p "$prompt" --agent "$agent" --permission-mode "$mode" \
      --allowedTools "${ALLOW[@]}" --max-budget-usd "$budget" \
      --output-format stream-json --verbose --no-session-persistence < /dev/null > "$W/$id.jsonl" 2> "$W/$id.err" ) &
done <<< "$CASES"
wait

python3 -I "$HARNESS/report.py" "$W"
echo "work dir: $W   (per-agent report: $W/<agent>-RESULTADO.md)"
