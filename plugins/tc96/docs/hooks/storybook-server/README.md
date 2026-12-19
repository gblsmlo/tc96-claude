---
description: "O hook storybook-server: sobe o Storybook só enquanto um agente precisa de um navegador e derruba a árvore de processos depois."
docs:
  - https://code.claude.com/docs/en/tools-reference.md#background-commands
  - https://code.claude.com/docs/en/sub-agents.md
  - https://code.claude.com/docs/en/desktop.md
---

# storybook-server

Script: [`.claude/hooks/storybook-server.sh`](../../../hooks/storybook-server.sh)

Sobe o Storybook de um projeto só enquanto um agente precisa de um navegador e derruba a árvore inteira de processos depois. O mesmo script é a ferramenta do agente (`start`, `wait`, `stories`, `status`, `stop`) e o hook de segurança dele (`stop --hook`). Nenhum agente ou skill do pacote o liga hoje: o único agente que o usava, o `storybook-check`, foi removido.

**Por que existe:** o servidor de desenvolvimento do Storybook consome CPU e memória enquanto fica no ar. A maior parte da validação (interações e axe pelo `@storybook/addon-vitest`) roda sem ele. Pela documentação do Claude Code (background commands):
- um comando em background iniciado pela conversa principal ou por um subagent **em background** continua rodando depois da resposta final;
- só o de um subagent em primeiro plano para quando o subagent termina.

O hook garante que o servidor caia junto com o agente nos dois casos.

## Quando roda

- **Evento:** `Stop` no frontmatter de um agente. Num subagent, o Claude Code converte esse `Stop` em `SubagentStop`. O hook só existe enquanto o agente roda (sub-agents). O `timeout` é de 30 s.
- **Onde está ligado:** em nenhum agente ou skill do pacote. Se for ligar, ligue só em agente e não em skill: hook de skill fica ativo pelo resto da sessão, e o `Stop` dispara ao fim de toda resposta.
- No agente, o comando deve procurar em `$CLAUDE_PROJECT_DIR/.claude/hooks` e depois no link `hooks` que o `install.sh global` cria na pasta de configuração do usuário, e sair com 0 se não achar em nenhum.

## Modos

| Modo | O que faz |
|---|---|
| `start` | Resolve o comando e a porta e roda o servidor em primeiro plano (o agente chama com `run_in_background: true`). Se a porta já responde, imprime `reuse:` e sai sem assumir esse servidor. |
| `wait` | Espera até `http://localhost:<porta>/index.json` responder. Limite de `STORYBOOK_WAIT_TIMEOUT` segundos (180). Falha logo se o processo morreu. |
| `stories [filtro]` | Lista `id`, `título` e `nome` das stories do `index.json`, sem as entradas `docs`, filtradas pelo texto. |
| `status` | `running` (deste script ou de outro) ou `stopped`. |
| `stop` | Para a árvore de processos que o `start` subiu: TERM em todos, espera até 10 s, depois KILL. Sem estado, não faz nada. |
| `stop --hook` | O mesmo, lendo o `cwd` do JSON do evento na entrada padrão, em silêncio. |

## De onde vêm o comando e a porta

1. `STORYBOOK_CMD` e `STORYBOOK_PORT`, se definidas.
2. `.claude/launch.json` na raiz do projeto, o mesmo arquivo que o app desktop usa para dev servers (desktop):
   - escolhe a configuração com o nome `STORYBOOK_CONFIG` (padrão `storybook`), ou a primeira cujo nome contém "storybook";
   - usa `runtimeExecutable` + `runtimeArgs`, `port` e `cwd`;
   - linhas de comentário `//` são ignoradas.
3. O script `storybook` do `package.json`: `bun run storybook` quando há `bun.lock`, senão `npm run storybook`, na porta 6006.

A raiz do projeto é o topo do repositório git. Fora de um repositório, é a pasta mais próxima com `.claude/`.

## Segurança

- **Só para o que ele subiu.** O estado guarda o PID, a porta e o horário de início do processo. Se o PID passou a ser outro processo (o horário não bate), o `stop` não mata nada.
- **Nunca mata por porta.** Um Storybook que você subiu na mão aparece como `reuse:` e continua no ar.
- **Estado** em `${TMPDIR:-/tmp}/claude-storybook-server/`, uma entrada por projeto.

## Variáveis

| Variável | Padrão | Efeito |
|---|---|---|
| `STORYBOOK_CMD` | vazio | comando a rodar (via `bash -c`), no lugar do `launch.json` |
| `STORYBOOK_PORT` | da configuração, ou `6006` | porta |
| `STORYBOOK_CONFIG` | `storybook` | nome da configuração no `launch.json` |
| `STORYBOOK_WAIT_TIMEOUT` | `180` | segundos de espera do `wait` |
| `STORYBOOK_SERVER_LOG` | vazio | caminho de um log com uma linha por ação |

## Requisitos

`bash`, `jq`, `curl`, `pgrep` e `ps`.

## Teste manual

```bash
bash .claude/hooks/storybook-server.sh start &      # o agente usa run_in_background
bash .claude/hooks/storybook-server.sh wait
bash .claude/hooks/storybook-server.sh stories button
echo '{"cwd":"'"$PWD"'"}' | bash .claude/hooks/storybook-server.sh stop --hook
bash .claude/hooks/storybook-server.sh status      # stopped: nothing on :6006
```

Medido no tc96-parttens (Storybook 10, 1.633 stories):
- o `wait` respondeu em 4 s;
- o `stop --hook`, chamado de `apps/storybook`, encerrou os 6 processos (`bun`, `bun`, o processo do Storybook e três `esbuild`) e liberou a porta.

## Limitações

- **Dois agentes no mesmo projeto ao mesmo tempo:** o segundo vê `reuse:` e usa o servidor do primeiro, e o primeiro o derruba ao terminar.
- **Porta fixa no comando:** se o comando ignora `STORYBOOK_PORT`, como o `storybook dev -p 6006` do tc96-parttens, a porta tem de bater com a do `launch.json`.
- **Saída do Claude Code:** se o Claude Code fecha antes do hook rodar, a limpeza fica com ele. A documentação diz que as tarefas em background são encerradas na saída.
