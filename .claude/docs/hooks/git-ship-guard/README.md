# git-ship-guard

Garante que commit, push, abrir PR e mergear PR saiam só do agente `git-ship` rodando em Haiku.

## Por que o frontmatter não basta

O modelo de um subagente segue esta ordem: o `model` passado na chamada do Agent tool, depois o `model` do frontmatter, depois `CLAUDE_CODE_SUBAGENT_MODEL`. Quem chama pode passar por cima do `model: haiku` do `git-ship`, e qualquer sessão pode rodar `git commit` sem chamar o agente.

## O que o hook confere

| Chamada | Libera quando |
|---|---|
| Bash com `git commit`, `git push`, `gh pr create`, `gh pr merge`, ou `gh api` que escreve em `pulls` | `agent_type` é `git-ship`, existe `agent_id`, e `agent-<agent_id>.meta.json` registra `agentType: git-ship` e um modelo `claude-haiku-*` |
| Agent tool com `subagent_type: git-ship` | `model` ausente ou `haiku` |
| MCP do GitHub que cria, mergeia ou faz push | a mesma regra do Bash |

O `meta.json` fica ao lado da transcrição da sessão (`<sessão>/subagents/agent-<id>.meta.json`) e registra o modelo que o subagente usou de fato. Exigir `agent_id` recusa uma sessão principal aberta com `--agent git-ship`.

Sem `agent_id`, sem `meta.json` ou com o hook quebrado em uma chamada que parece de entrega, o hook nega.

## O que fica de fora

- Comandos que a pessoa digita no próprio terminal.
- Um comando escondido em um script (`./ship.sh` que roda `git push` por dentro).
- `disableAllHooks` ligado.
- Agentes que rodam no GitHub Actions (`claude-code-action`).

## Registro e testes

- Cada decisão vai para `GIT_SHIP_GUARD_LOG`, por padrão `${TMPDIR:-/tmp}/git-ship-guard.log`.
- Testes: `python3 .claude/hooks/tests/test_git_ship_guard.py`.
- `./install.sh global` mescla o hook em `~/.claude/settings.json`; rodar de novo não duplica.
