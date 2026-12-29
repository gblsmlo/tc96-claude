# Hooks

Os scripts que o `hooks.json` do plugin liga, ou que uma skill ou o `settings.json` liga à mão.

| Hook | Evento | Ligado em | O que faz | Regra |
|---|---|---|---|---|
| `biome-format.sh` | PostToolUse | nenhum agente ou skill do pacote; ligar à mão | formata e corrige o arquivo editado com o Biome e devolve o que sobrou | nenhuma ainda |
| `bun-format.sh` | PostToolUse (`matcher: Edit\|Write\|MultiEdit`, 120 s) | `hooks.json` do plugin (toda edição) | camada arquivo: formata o arquivo editado com `bun fmt`, aplica as correções seguras do `bun lint`, checa os tipos só dele com `bun check --no-follow-imports` e devolve o que sobrou; calado quando passa, sem config de `fmt`/`lint` e sem script `typecheck` = `bun check`; uma edição de código ou config (JS/TS, JSON, TOML, `bun.lock`) marca a sessão para o `bun-verify.sh` | `TOOL-04`, `TOOL-10`, `TOOL-12` |
| `bun-verify.sh` | Stop (900 s) | `hooks.json` do plugin | camada escopo: quando o `package.json` da raiz tem o script `test:changed`, roda só ele, uma vez, a partir da raiz (até 840 s); sem ele, `typecheck` e testes (scripts `typecheck` e `test` de cada pacote, senão `bun check`, quando há `tsconfig.json` no pacote ou na raiz, e `bun test`, quando há arquivo de teste com nome do Bun), a partir da raiz do repositório, dos pacotes alterados (contra `origin/HEAD`, ou o commit da primeira edição da sessão) e dos que declaram um deles diretamente como dependência `workspace:`; uma config fora dos pacotes (JSON, TOML, lockfile, `*.config.*`, `.*rc`) não amplia o escopo: o relatório e o log a citam como deixada para o CI; só em projeto Bun (`bun.lock`, `bun.lockb` ou `bunfig.toml`), depois de uma edição marcada na sessão e quando o código mudou desde o último passe; calado quando passa, bloqueia com os comandos para rodar de novo quando falha (até 3 vezes); o `test:changed` roda pelo `check-record.py`, então um passe gravado no mesmo código é reaproveitado; com uma entrega aberta no worktree (`check-record.py delivery open`) e ainda não enviada, não roda nada: volta a checar quando ela é enviada ou fechada | `TOOL-12`, `TEST-08`, `TEST-10`, `TEST-11`, `TOOL-10` |
| `check-record.py` | nenhum (script) | `bun-verify.sh`, o agente `fullstack-solo` e as skills `task-builder`, `build-judge` e `git-ship` | roda um comando de checagem e grava o registro (comando, pasta, estado do código com arquivos não commitados, código de saída, tempo, contagens, caminho da saída) na pasta git do worktree; reaproveita o registro só quando passou, o estado do código é o mesmo e o comando e a pasta são os mesmos; `delivery open/close/deferring` marca a entrega em andamento; `measures` soma execuções, reusos e tempo | `TEST-11` |
| `block-remote-db.py` | PreToolUse (`if` por esquema de URL, `onFailure: block`) | `hooks.json` do plugin (todo comando com URL de banco) | nega o comando que traz uma URL de banco (`postgres`, `mysql`, `mariadb`, `mongodb`) cujo host não é local | `DRZ-MIG-08` |
| `block-push-default.py` | PreToolUse (`if` por `git *push*` e `gh *--admin*`, `onFailure: block`) | `hooks.json` do plugin (toda sessão, subagentes incluídos) | nega o push que chega em `main` ou `master` (pelo nome, sem refspec estando nela, por `@{push}`, `--all`, `--mirror`), o push forçado (`--force`, `-f`, refspec com `+`; `--force-with-lease` passa) e o `gh pr merge --admin`; lê o comando como texto, então não vê push feito por script, alias, variável de shell ou API | `GH-10`, `GH-13`, `GH-07` |
| `allow-scoped-paths.py` | PreToolUse (`matcher: Bash`) | nenhum agente ou skill do pacote; ligar à mão no `settings.json` | aprova `rm`, `mv` e `git worktree remove` quando todo caminho está em `.claude/worktrees/`, no rascunho da sessão (`/tmp/claude-<uid>`) ou em `TC96_FREE_PATHS`; fora disso fica em silêncio | nenhuma ainda |
| `storybook-server.sh` | Stop (vira SubagentStop) | nenhum agente ou skill do pacote | derruba o Storybook que o script subiu, com a árvore de processos; também serve para `start`, `wait`, `stories` e `stop` | nenhuma ainda |

Pontos em comum:
- leem o JSON do evento pela entrada padrão;
- ficam em silêncio quando não há nada a dizer;
- nunca baixam nada;
- guardam o estado em `${TMPDIR:-/tmp}`;
- cada um aceita uma variável `*_LOG` para depuração;
- os ligados no frontmatter de uma skill só rodam em pasta confiável.
