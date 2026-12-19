# Hooks

Os scripts que as skills do pacote ligam no frontmatter. Cada um tem a sua explicação em `.claude/docs/hooks/<hook>/README.md`.

| Hook | Evento | Ligado em | O que faz | Regra | Explicação |
|---|---|---|---|---|---|
| `biome-format.sh` | PostToolUse | skills que escrevem frontend | formata e corrige o arquivo editado com o Biome e devolve o que sobrou | nenhuma ainda | [README](../docs/hooks/biome-format/README.md) |
| `bun-format.sh` | PostToolUse | nenhum agente ou skill do pacote | formata o arquivo editado com `bun fmt`, aplica as correções seguras do `bun lint` e devolve o que sobrou | nenhuma ainda | [README](../docs/hooks/bun-format/README.md) |
| `bun-verify.sh` | Stop | skills Drizzle e Elysia | `tsc --noEmit` e `bun test` antes de encerrar; o resultado vai para o bloco de entrega | nenhuma ainda | [README](../docs/hooks/bun-verify/README.md) |
| `playwright-check.sh` | PostToolUse | `playwright-build`, `playwright-diagnose` | autocheck de 12 itens no teste editado; devolve cada ✗ com o ID `PW-*` | `PW-*` (o ID de cada item ✗), `skills/playwright-build/references/autoverificacao.md` | [README](../docs/hooks/playwright-check/README.md) |
| `git-commit-check.py` (em `skills/git-ship/scripts/`) | PreToolUse (`if: Bash(git *commit*)`, `onFailure: block`) | `hooks.json` do plugin (todo commit), `git-ship` | nega o commit que acrescenta um segredo, cuja mensagem quebra Conventional Commits ou que traz linha de atribuição (`Co-Authored-By`) | `CC-01` a `CC-10` para a mensagem, `skills/git-ship/references/conventional-commit-rules.md`; segredo e linha de atribuição: nenhuma ainda | [README](../docs/hooks/git-commit-check/README.md) |
| `block-remote-db.py` | PreToolUse (`if` por esquema de URL, `onFailure: block`) | `hooks.json` do plugin (todo comando com URL de banco) | nega o comando que traz uma URL de banco (`postgres`, `mysql`, `mariadb`, `mongodb`) cujo host não é local | nenhuma ainda | [README](../docs/hooks/block-remote-db/README.md) |
| `block-push-default.py` (em `skills/git-ship/scripts/`) | PreToolUse (`if: Bash(git *push*)`, `onFailure: block`) | `hooks.json` do plugin (todo push), `git-ship` | nega o `git push` que chega à `main` ou à `master`: refspec de destino, `HEAD` ou nenhum refspec estando nelas, `--all`, `--mirror` | nenhuma ainda | [README](../docs/hooks/block-push-default/README.md) |
| `allow-scoped-paths.py` | PreToolUse (`matcher: Bash`) | nenhum agente ou skill do pacote; ligar à mão no `settings.json` | aprova `rm`, `mv` e `git worktree remove` quando todo caminho está em `.claude/worktrees/`, no rascunho da sessão (`/tmp/claude-<uid>`) ou em `TC96_FREE_PATHS`; fora disso fica em silêncio | nenhuma ainda | [README](../docs/hooks/allow-scoped-paths/README.md) |
| `storybook-server.sh` | Stop (vira SubagentStop) | nenhum agente ou skill do pacote | derruba o Storybook que o script subiu, com a árvore de processos; também serve para `start`, `wait`, `stories` e `stop` | nenhuma ainda | [README](../docs/hooks/storybook-server/README.md) |

Pontos em comum:
- leem o JSON do evento pela entrada padrão;
- ficam em silêncio quando não há nada a dizer;
- nunca baixam nada;
- guardam o estado em `${TMPDIR:-/tmp}`;
- cada um aceita uma variável `*_LOG` para depuração;
- só rodam em pasta confiável, porque são hooks de frontmatter.
