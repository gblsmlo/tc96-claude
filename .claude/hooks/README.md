# Hooks

Os scripts que os agentes e as skills do pacote ligam no frontmatter. Cada um tem a sua explicação em `.claude/docs/hooks/<hook>/README.md`.

| Hook | Evento | Ligado em | O que faz | Explicação |
|---|---|---|---|---|
| `biome-format.sh` | PostToolUse | builders frontend, skills que escrevem frontend | formata e corrige o arquivo editado com o Biome e devolve o que sobrou | [README](../docs/hooks/biome-format/README.md) |
| `bun-format.sh` | PostToolUse | `backend-builder` | formata o arquivo editado com `bun fmt`, aplica as correções seguras do `bun lint` e devolve o que sobrou | [README](../docs/hooks/bun-format/README.md) |
| `bun-verify.sh` | Stop | `backend-builder`, skills Drizzle e Elysia | `tsc --noEmit` e `bun test` antes de encerrar; o resultado vai para o bloco de entrega | [README](../docs/hooks/bun-verify/README.md) |
| `playwright-check.sh` | PostToolUse | `playwright-build`, `playwright-diagnose` | autocheck de 12 itens no teste editado; devolve cada ✗ com o ID `PW-*` | [README](../docs/hooks/playwright-check/README.md) |
| `git-commit-check.py` | PreToolUse (`if: Bash(git *commit*)`, `onFailure: block`) | `git-ship`, `conventional-commit` | nega o commit que acrescenta um segredo ou cuja mensagem quebra Conventional Commits | [README](../docs/hooks/git-commit-check/README.md) |
| `git-ship-guard.py` | PreToolUse (`Bash\|Agent\|Task\|mcp__.*github.*`) | `settings.json` do pacote, em toda sessão | nega commit, push, abrir e mergear PR fora de um `git-ship` cujo `meta.json` registra um modelo Haiku | [README](../docs/hooks/git-ship-guard/README.md) |
| `storybook-server.sh` | Stop (vira SubagentStop) | `storybook-check` | derruba o Storybook que o agente subiu, com a árvore de processos; o agente também usa o script para `start`, `wait`, `stories` e `stop` | [README](../docs/hooks/storybook-server/README.md) |

Pontos em comum:
- leem o JSON do evento pela entrada padrão;
- ficam em silêncio quando não há nada a dizer;
- nunca baixam nada;
- guardam o estado em `${TMPDIR:-/tmp}`;
- cada um aceita uma variável `*_LOG` para depuração;
- só rodam em pasta confiável, porque são hooks de frontmatter.
