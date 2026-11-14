# tc96-claude

Agentes, skills e hooks do Claude Code para monorepos TypeScript com Bun: backend em Elysia e Drizzle, clientes em React consumindo a API pelo Eden, mais escritores de design docs. Tudo fica em `.claude/` e vale para o projeto em que for instalado.

## Instalação

O pacote tem duas partes: a pasta `.claude/` (agentes, skills, hooks, bases de conhecimento e permissões) e o `.mcp.json`, que declara o servidor MCP da skill `chrome-devtools`. Instale de um destes jeitos:

| Onde | Para quem | Atualiza com |
|---|---|---|
| **No projeto** (`<projeto>/.claude/`) | o time inteiro, porque vai para o git do projeto | repetir os passos 1 a 3 |
| **Na máquina** (`~/.claude/`, com symlinks) | você, em todos os projetos | `git pull` e repetir o passo 2 |

Os dois jeitos funcionam porque:
- as skills acham os próprios arquivos pela pasta delas (`${CLAUDE_SKILL_DIR}`), e os links entre arquivos são relativos;
- os hooks procuram o script em `.claude/hooks` do projeto e depois em `~/.claude/hooks`;
- os agentes resolvem `.claude/…` do mesmo jeito.

Os comandos abaixo precisam de `git`, `jq` e `rsync`. Confira os [pré-requisitos](#pré-requisitos) de cada parte antes.

### No projeto

Rode na raiz do projeto.

**1. Baixe o pacote** numa pasta temporária:

```bash
PKG=$(mktemp -d)/tc96-claude
git clone --depth 1 git@github.com:gblsmlo/tc96-claude.git "$PKG"
```

**2. Copie a `.claude/`, menos o `settings.json`.** Se o projeto ainda não tem `.claude/`, ela é criada. Arquivos do projeto com o mesmo nome de um arquivo do pacote são sobrescritos. Os outros ficam.

```bash
rsync -a --exclude settings.json "$PKG/.claude/" .claude/
```

**3. Mescle as permissões e o servidor MCP.** Isto acrescenta ao `.claude/settings.json` e ao `.mcp.json` do projeto o que falta do pacote. O que o projeto já tinha fica, e nada é duplicado. Pode rodar de novo a cada atualização.

```bash
S=.claude/settings.json; [ -f "$S" ] || echo '{}' > "$S"
jq -s 'def u(a; b): (a // []) + ((b // []) - (a // []));
  .[0] as $m | .[1] as $p | $m
  | .permissions.allow = u($m.permissions.allow; $p.permissions.allow)
  | .permissions.deny  = u($m.permissions.deny;  $p.permissions.deny)
  | .enabledMcpjsonServers = u($m.enabledMcpjsonServers; $p.enabledMcpjsonServers)' \
  "$S" "$PKG/.claude/settings.json" > "$S.new" && mv "$S.new" "$S"

M=.mcp.json; [ -f "$M" ] || echo '{}' > "$M"
jq -s '.[0].mcpServers = ((.[0].mcpServers // {}) + .[1].mcpServers) | .[0]' \
  "$M" "$PKG/.mcp.json" > "$M.new" && mv "$M.new" "$M"
```

**4. Ignore o que é local.** Os agentes de build criam worktrees temporários em `.claude/worktrees/`:

```bash
for l in .claude/worktrees/ .claude/settings.local.json; do grep -qxF "$l" .gitignore 2>/dev/null || echo "$l" >> .gitignore; done
```

**5. Faça os ajustes do projeto** (veja [Em cada projeto](#em-cada-projeto)), **confira** (veja [Conferir a instalação](#conferir-a-instalação)) e **commite** `.claude/`, `.mcp.json` e `.gitignore`.

### Na máquina (`~/.claude`)

Os symlinks apontam para um clone do repositório, então um `git pull` atualiza tudo. Nada é sobrescrito: um nome que já existe no `~/.claude` é pulado.

**1. Clone o pacote numa pasta fixa.** Os links apontam para ela, então não a mova depois. Deixe o clone na `main`: os hooks rodam o que estiver no checkout.

```bash
TC96=~/www/tc96-claude
git clone git@github.com:gblsmlo/tc96-claude.git "$TC96"
```

**2. Crie os links.** O comando também apaga os links que ficaram quebrados porque um agente ou uma skill saiu do pacote. Rode de novo depois de cada `git pull`, para ligar o que for novo.

```bash
TC96=~/www/tc96-claude; R="$TC96/.claude"
mkdir -p ~/.claude/skills ~/.claude/agents
find ~/.claude/skills ~/.claude/agents -maxdepth 1 -xtype l -lname "$R/*" -delete
for s in "$R"/skills/*/; do n=$(basename "$s"); [ -e ~/.claude/skills/$n ] || ln -s "${s%/}" ~/.claude/skills/$n; done
for a in "$R"/agents/*.md; do n=$(basename "$a"); [ -e ~/.claude/agents/$n ] || ln -s "$a" ~/.claude/agents/$n; done
for d in hooks docs referencias; do [ -e ~/.claude/$d ] || ln -s "$R/$d" ~/.claude/$d; done
```

**3. Mescle as permissões no `~/.claude/settings.json`.** Os bloqueios (push para `main`, `--force`, `rm -rf`, `git stash`, leitura de `.env`, regravação de snapshots) e as liberações (skills, `storybook-server.sh`, leitura do git e do `gh`) passam a valer em todos os projetos. Antes, uma cópia de segurança vai para `settings.json.bak`.

```bash
S=~/.claude/settings.json; [ -f "$S" ] || echo '{}' > "$S"; cp "$S" "$S.bak"
jq -s 'def u(a; b): (a // []) + ((b // []) - (a // []));
  .[0] as $m | .[1] as $p | $m
  | .permissions.allow = u($m.permissions.allow; $p.permissions.allow)
  | .permissions.deny  = u($m.permissions.deny;  $p.permissions.deny)' \
  "$S.bak" "$R/settings.json" > "$S"
```

**4. Registre o servidor MCP no escopo do usuário.** Ele fica disponível em todos os projetos, sem `.mcp.json`:

```bash
claude mcp add --scope user chrome-devtools -- npx -y chrome-devtools-mcp@1.11.0 --isolated --no-usage-statistics
```

**5. Faça os ajustes de cada projeto** (abaixo) e **confira**.

**Atualizar:**

```bash
git -C ~/www/tc96-claude pull --ff-only
```

Depois, repita o passo 2. Se o `settings.json` do pacote mudou, repita também o passo 3.

**Desinstalar:**

```bash
R=~/www/tc96-claude/.claude
find ~/.claude/skills ~/.claude/agents -maxdepth 1 -type l -lname "$R/*" -delete
for d in hooks docs referencias; do [ -L ~/.claude/$d ] && unlink ~/.claude/$d; done
claude mcp remove --scope user chrome-devtools
```

As permissões mescladas continuam no `~/.claude/settings.json`. Restaure o `settings.json.bak` se quiser tirá-las.

Num projeto que também tem o pacote em `.claude/`, a skill da máquina tem precedência quando o nome é igual. Se os dois apontam para o mesmo clone, não há diferença.

### Em cada projeto

Vale para os dois jeitos de instalar:

- **Aceite o diálogo de confiança** na primeira vez que abrir o Claude Code no projeto. Sem isso, os hooks dos agentes e das skills não rodam.
- **Na instalação na máquina,** ponha `.claude/worktrees/` no `.gitignore` do projeto (passo 4 da instalação no projeto).
- **Para o `storybook-check`,** o projeto precisa do script `storybook` no `package.json` (que usa a porta 6006), ou de um `.claude/launch.json` como este, que também serve ao app desktop:

  ```json
  {
    "version": "0.0.1",
    "configurations": [
      { "name": "storybook", "runtimeExecutable": "bun", "runtimeArgs": ["run", "storybook"], "port": 6006 }
    ]
  }
  ```

  A `port` tem de ser a mesma do comando. No tc96-parttens, por exemplo, o comando é `storybook dev -p 6006`.
- **Para o `chrome-devtools`:** Google Chrome e Node 20.19 ou mais recente. Na primeira vez que o servidor é usado, o Claude Code pede aprovação.

### Conferir a instalação

Na raiz de um projeto:

```bash
claude mcp get chrome-devtools                    # Status: ✔ Connected
jq '.permissions.allow | length' .claude/settings.json ~/.claude/settings.json 2>/dev/null
H=$( [ -d .claude/hooks ] && echo .claude/hooks || echo ~/.claude/hooks )
ls "$H"                                           # biome-format, bun-verify, git-commit-check, playwright-check, storybook-server
bash "$H/storybook-server.sh" status              # num projeto com Storybook: "stopped: nothing on :6006"
```

No Claude Code, pergunte "quais agentes e skills você tem?" (o comando `/agents` foi removido). A lista deve trazer os 15 agentes, incluindo `storybook-check` e `git-ship`.

### Pré-requisitos

| Ferramenta | Para quê | Sem ela |
|---|---|---|
| Claude Code (testado na 2.1.318) | tudo | — |
| `git` | `frontend-build` e `frontend-sliced-build` rodam num worktree temporário (`isolation: worktree`), e o repositório precisa de pelo menos um commit | o agente de build não inicia |
| `bun` e `typescript` no projeto | hook `bun-verify` (roda `tsc --noEmit` e `bun test` ao encerrar) e os scanners das skills | o hook sai em silêncio; os scanners avisam que pularam |
| `biome.json` e `@biomejs/biome` no projeto | hook `biome-format` (formata só o arquivo editado) | o hook não faz nada; sem config, ele não impõe estilo |
| `python3` | sonda FSD (`fsd_probes.py`), checagens estáticas e o hook `git-commit-check` | a skill FSD só lê o código; o `git-ship` não consegue commitar, porque o hook falha e o `onFailure: block` barra o commit |
| `jq` | hooks | os hooks não conseguem ler a entrada |
| `rg` (ripgrep) | sondas das skills React, TanStack e Tailwind | as sondas pulam essas buscas |
| `@playwright/test` no projeto, com os navegadores instalados (`bunx playwright install`) | skills `playwright-*` | as sondas e o autocheck não conseguem rodar a suíte |
| Google Chrome, Node ≥ 20.19 e o servidor `chrome-devtools` no `.mcp.json` | skill `chrome-devtools` (depurar, inspecionar e medir páginas num Chrome isolado) | a skill avisa que o servidor não está conectado |
| `curl`, `pgrep` e o Storybook no projeto (`.claude/launch.json` com uma configuração `storybook`, ou o script `storybook` no `package.json`) | agente `storybook-check` e hook `storybook-server` | o agente roda só os testes das stories e diz que não conseguiu subir o servidor |

## O que vem no pacote

### Agentes (`.claude/agents/`)

| Agente | Use quando | Modelo · esforço | Edita? |
|---|---|---|---|
| `frontend-explore` | localizar código, de frontend ou de backend ("onde está…", "quem usa…"), antes de agir | haiku · low | não |
| `frontend-build` | criar ou mudar código React (componente, rota, query, form, story) num projeto **Feature-Based** | opus · high | sim, num worktree |
| `frontend-review` | dar veredito num diff ou PR frontend Feature-Based | sonnet · high | não |
| `frontend-audit` | saúde do frontend inteiro, periódico ou antes de uma entrega grande | opus · xhigh | não |
| `frontend-sliced-build` | o mesmo que `frontend-build`, num projeto **Feature-Sliced Design** | opus · high | sim, num worktree |
| `frontend-sliced-review` | veredito num diff FSD (camadas, imports, APIs públicas) | sonnet · high | não |
| `frontend-sliced-audit` | arquitetura FSD do projeto inteiro | opus · xhigh | não |
| `backend-build` | criar ou mudar o backend: tabela, contrato e funções em `packages/core/<domínio>` e o módulo Elysia em `apps/api`, mantendo o `type App` exportado | opus · high | sim, num worktree |
| `backend-review` | dar veredito num diff de backend: camadas, Drizzle, migrações, rotas e status HTTP, testes | sonnet · high | não |
| `monorepo-audit` | as camadas do monorepo inteiro: direção das dependências, superfície pública dos pacotes, o que vaza para o navegador, o que o CI garante | opus · xhigh | não |
| `sdd-verifier` | o verificador independente do fluxo `tlc-spec-driven`: julga se cada teste prova o seu critério; chamado pela skill, não por você | opus · high | só o `verification.md` |
| `doc-writer` | escrever ADR, epic, feature, story, tasks, bug report ou descrição de PR **já decididos** | haiku · medium | só o documento |
| `doc-writer-deep` | escrever PRD ou spec técnica já decididos | sonnet · high | só o documento |
| `git-ship` | levar o trabalho pronto para o GitHub: commits por intenção (Conventional Commits), push das próprias branches, PR com corpo da `doc-pr`, PRs empilhados (um por camada: core, api, cliente) e release (versão SemVer, `CHANGELOG.md`, PR de release, release no GitHub). Cada commit passa pelo hook `git-commit-check`. O PR só abre pronto com o veredito de um review, senão vai como rascunho. Depois do merge, e só quando pedido, remove as branches e os worktrees locais já mesclados | sonnet · medium | só git, `CHANGELOG.md` e a versão |
| `storybook-check` | validar UI no Storybook: roda os testes das stories sem servidor e só sobe o Storybook quando precisa ver no navegador (screenshot, tema, console), inspeciona pelo `chrome-devtools` e derruba o servidor antes de responder | sonnet · medium | não |

**O fluxo que os agentes assumem num monorepo:**

```
database  ◄──  packages/core/<domínio>  ◄──  apps/api  ◄┈┈ type App ┈┈  apps/admin
(Postgres)     tabela, contrato,            módulo Elysia     feature em TanStack Start
               funções (db, input)          por domínio       consumindo a API pelo Eden
```

O `backend-build` escreve as duas camadas do meio, e o `frontend-build` (ou `frontend-sliced-build`) escreve o cliente. O cliente importa a API **só com `import type { App }`**. O `monorepo-audit` confere tudo isso. Se o repositório já decidiu outro layout, os agentes seguem o do repositório.

**Feature-Based ou Feature-Sliced?** O Claude escolhe pelo layout: `shared/` junto com `pages/`, `entities/` ou `widgets/` é FSD (agentes `frontend-sliced-*`); `features/` + `shared/` sem essas camadas é Feature-Based (agentes `frontend-*`).

### Skills (`.claude/skills/`)

| Família | Skills | Base de conhecimento |
|---|---|---|
| React | `react-developer`, `react-structure`, `react-review`, `react-audit`, `react-hook-form` | `.claude/docs/react/` |
| TanStack | `tanstack-router`, `tanstack-query`, `tanstack-review` | `.claude/docs/tanstack/` |
| Tailwind e Storybook | `tailwind-build`, `tailwind-review`, `storybook-story` | dentro de cada skill e `.claude/referencias/` |
| Feature-Sliced Design | `fsd-build`, `fsd-review`, `fsd-audit` | `.claude/docs/fsd/` |
| Drizzle | `drizzle-query`, `drizzle-mutation`, `drizzle-zod`, `drizzle-review` | `.claude/docs/drizzle/` |
| Elysia | `elysia-build`, `elysia-schema`, `elysia-eden`, `elysia-openapi`, `elysia-diagnose` | `.claude/docs/elysia/` |
| Bun | `bun-workspace`, `bun-runtime`, `bun-test-build`, `bun-test-review` | `.claude/docs/bun/` |
| HTTP | `http-contract`, `http-review`, `http-diagnose` | `.claude/referencias/http*.md` |
| Playwright (E2E) | `playwright-build`, `playwright-review`, `playwright-diagnose` (visão geral em `.claude/docs/playwright/README.md`) | `.claude/referencias/playwright*.md` |
| Navegador (Chrome DevTools) | `chrome-devtools` | dentro da skill; origem em `.claude/docs/chrome-devtools/` |
| Spec-driven (Tech Lead's Club) | `tlc-spec-driven` | dentro da skill; origem em `.claude/docs/tlc/` |
| Design docs | `doc-prd`, `doc-spec`, `doc-adr`, `doc-epic`, `doc-feature`, `doc-story`, `doc-tasks`, `doc-bug`, `doc-pr` | `.claude/docs/design-docs/` |
| Git e GitHub | `conventional-commit` (mensagem, validador e `release_notes.py` para versão e changelog), `gh-cli` (PR, stack, release e CI pelo `gh`, sem modo interativo) | dentro das skills; origem em `.claude/docs/conventional-commit/` e `.claude/docs/gh-cli/` |

As skills são acionadas pela descrição, então basta pedir a tarefa. As de Drizzle e Elysia terminam com um **bloco de entrega**: arquivos alterados, IDs das regras aplicadas, saída do `tsc` e do `bun test`, e o que não foi verificado. As de design docs rodam dentro do agente escritor (`doc-writer` ou `doc-writer-deep`), num contexto limpo, sem busca e sem shell.

### Hooks (`.claude/hooks/`)

Cada hook tem uma explicação própria em `.claude/docs/hooks/<hook>/README.md` (índice em [`.claude/hooks/README.md`](.claude/hooks/README.md)).

- **`biome-format.sh`** (PostToolUse, ligado no `frontend-build` e nas skills que escrevem frontend): formata e aplica correções seguras só no arquivo editado, e devolve ao Claude os diagnósticos que sobrarem.
- **`bun-verify.sh`** (Stop, ligado nas skills Drizzle e Elysia que escrevem código): antes de encerrar, roda `tsc --noEmit` e `bun test`. Se falhar, impede o encerramento e devolve a saída (no máximo 3 vezes seguidas); se passar, entrega o resumo uma vez para o bloco de entrega.
- **`playwright-check.sh`** (PostToolUse, ligado na `playwright-build` e na `playwright-diagnose`): depois de cada edição de um teste Playwright, roda o autocheck de 12 itens da `playwright-build` naquele arquivo e devolve ao Claude cada item ✗, com o ID `PW-*` e as linhas. Só age em arquivos de teste (`.spec`, `.test`, `.e2e` ou que importem `@playwright/test`) de um projeto com `playwright.config.*`, e não repete o aviso para o mesmo conteúdo.
- **`git-commit-check.py`** (PreToolUse com `if: Bash(git *commit*)` e `onFailure: block`, ligado no `git-ship` e na `conventional-commit`): antes de cada commit, varre as linhas que ele vai acrescentar, incluindo o que um `git add` no mesmo comando vai pôr. Nega o commit quando acha um segredo (chaves e tokens conhecidos, senha literal, URL de banco com senha, `.env`, chave privada) e devolve `arquivo:linha` com o valor mascarado. Também valida a mensagem com o `check_message.py` quando o repositório segue Conventional Commits e não tem commitlint próprio. Se a varredura falhar, o commit é barrado em vez de passar sem ela.
- **`storybook-server.sh`** (Stop, que num subagent vira SubagentStop, ligado no `storybook-check`): o agente usa o script para subir o Storybook do projeto (comando e porta do `.claude/launch.json` ou do script `storybook` do `package.json`), esperar ficar pronto, listar as stories e derrubá-lo. O hook roda o `stop` de novo quando o agente termina, para o servidor não sobreviver ao agente nem se ele rodar em background. Só para o que o próprio script subiu: um Storybook seu já na porta é reaproveitado e continua no ar.

### Permissões (`.claude/settings.json`)

Liberadas sem pedir: as skills do pacote, os scripts delas, o `storybook-server.sh` (que o `storybook-check` usa para subir e derrubar o Storybook), leitura do git (`status`, `diff`, `log`, `show`, `grep`, `ls-files`), leitura do `gh` (`pr diff`, `pr view`, `pr list`, `pr checks`, `auth status`, `repo view`, `release view`, `run list`) e as checagens (`tsc`, `biome`, `bun test`).

**Push:** `git push -u origin <branch>` e `--force-with-lease` numa branch são permitidos, com confirmação a cada vez, para o `git-ship` abrir PRs. Bloqueados:
- push sem branch explícita (`git push`, `git push origin`, `HEAD`);
- push para `main` ou `master`, incluindo `x:main`;
- `--force`, `-f` e `+refspec`;
- apagar no remoto (`--delete`, `-d`, `:branch`);
- `--all`, `--mirror`, `--prune`, `--tags` e `--no-verify`;
- `gh pr merge --admin`, `gh repo delete` e `gh release delete`.

Também bloqueados: `git reset --hard`, `git clean`, `git stash`, `rm -rf`, leitura de `.env` e `playwright test -u`/`--update-snapshots` (regravar as imagens de referência é o jeito mais silencioso de fazer um teste visual errado passar). Esses bloqueios valem também para você dentro do Claude Code; quando precisar, rode o comando com `!` no prompt.

## Sugestões de uso

**Uma feature frontend, do começo ao fim:**

1. "Onde fica X e quem usa?" → `frontend-explore` levanta o contexto.
2. "Crie a tela Y com o formulário Z" → `frontend-build` (ou `frontend-sliced-build`) decide onde o código vive, escreve, formata pelo hook e roda as checagens.
3. O resultado fica num worktree em `.claude/worktrees/`. Revise e faça o merge da branch `worktree-agent-…`.
4. "Revise esse diff" → `frontend-review` (ou `frontend-sliced-review`) dá `approve`, `request changes` ou `block`, com `file:line` e a regra violada.

**Um domínio novo, do banco à tela:**

1. "Crie o domínio users: GET, POST e DELETE…" → `backend-build` escreve a tabela, a migração, o contrato e as funções no core, e o módulo na API. Roda `tsc` e `bun test --randomize`, e o hook `bun-verify` não deixa encerrar com eles vermelhos.
2. "Revise o backend" → `backend-review` dá o veredito, com as sondas do Drizzle e do HTTP coladas no relatório.
3. "Crie a tela de usuários no admin" → `frontend-build` consome a API pelo Eden, só com `import type { App }`.
4. Depois de uma entrega grande, ou a cada sprint → `monorepo-audit` confere as camadas e diz o que ainda não está protegido por CI.

Tarefas pequenas de backend ("essa listagem faz uma query por item", "valide o body da tabela users") também funcionam sem agente: a skill certa entra sozinha.

**Uma feature com spec e gates (fluxo Tech Lead's Club):** para features médias e grandes, em que você quer as decisões registradas antes do código.

1. "Especifique a feature de pedidos" → a `tlc-spec-driven` pergunta o que é decisão sua, escreve `.specs/features/<feature>/spec.md` com critérios EARS e **para para a sua aprovação**.
2. "Quebre em tarefas" → tarefas atômicas, cada uma com teste e gate, e **outra parada para aprovação**.
3. "Implemente as tarefas" → um commit por tarefa. Acima de ~8 tarefas, ela oferece lotes: `backend-build` para core e API, `frontend-build` (ou `frontend-sliced-build`) para os clientes, com merge do worktree depois de cada lote.
4. No fim, os testes rodam uma vez (`check_proofs.py`) e o `sdd-verifier`, que não escreveu nada, julga cada critério.

Os scripts Python da skill decidem as gates; precisam de `python3`. Como a skill e os agentes se encaixam está em `.claude/skills/tlc-spec-driven/references/tc96-integration.md`.

**Do código pronto ao PR (fluxo de git):**

1. **O builder** (`backend-build`, `frontend-build` ou `frontend-sliced-build`) trabalha num worktree. O Stop hook dele só deixa encerrar com o typecheck e os testes passando.
2. **Peça o review** em contexto limpo, por alguém que não escreveu o código: "revise esse diff" (`backend-review` ou `frontend-review`), ou `/code-review`.
3. **"Commite e abra o PR"** → o `git-ship`:
   - commita por intenção; o hook `git-commit-check` barra segredos e mensagens fora do padrão;
   - faz push só da própria branch (push para `main` e `--force` são bloqueados pelas permissões);
   - abre o PR pronto se houver o veredito do passo 2; sem ele, abre como rascunho.
4. **As checagens pesadas** (suíte completa, build, Storybook) ficam no CI do repositório, no PR. Não ponha nenhuma delas num hook antes de `gh pr create` (é o caso da issue #6).
5. **Depois do merge,** peça "limpe as branches mescladas". O `git-ship` remove as branches e os worktrees locais cujo PR foi mesclado sem commits depois. Branches remotas ficam: para o GitHub apagá-las no merge, rode `gh repo edit --delete-branch-on-merge`.

**Validar UI no Storybook sem deixar o servidor ligado:** depois de mudar um componente, peça "confira o Button no Storybook, claro e escuro". O `storybook-check`:
1. roda os testes das stories, que não precisam de servidor;
2. sobe o Storybook só se precisar ver no navegador;
3. inspeciona e tira os screenshots;
4. derruba o servidor e confirma que a porta ficou livre.

Se você já tem um Storybook aberto, ele usa o seu e não o derruba.

**Documentos:** decida o conteúdo na conversa e peça o documento ("registre o ADR: escolhemos Postgres para sessões porque…", "escreva o PRD com o que sabemos"). Se a decisão não foi tomada, o escritor devolve `blocked` com as perguntas, em vez de inventar.

**Saúde do projeto:** rode `frontend-audit` (ou `frontend-sliced-audit`) antes de uma entrega grande ou a cada sprint. Ele guarda as auditorias anteriores na memória do projeto e mostra a tendência: o que é novo, o que foi corrigido e o que segue aberto.

## Evals

As skills Drizzle, Elysia e Bun trazem casos de avaliação em `.claude/skills/<skill>/evals/` (2 por skill, no formato do `claude plugin eval`). Para rodar uma skill:

```bash
claude plugin eval .claude/skills/elysia-build --scaffold --allow-tools Bash Write Edit --trust-plugin --no-publish --runs 1
```

O `--scaffold` executa o `place-files.sh` de cada caso, que copia o projeto de teste e roda `bun install`. A exceção são os casos de `bun-workspace`, que testam a própria instalação. As skills `bun-*` trazem mais 8 casos, que ainda não foram medidos.

### Resultados das skills (2026-11-04)

18 casos das skills Drizzle e Elysia, em sonnet, uma execução por caso:

| Rodada | Critérios atendidos |
|---|---|
| Sem as skills | 108/150 (72%) |
| Com as skills | 128/150 (85%) |
| Com o bloco de entrega | **135/150 (90%)** |
| Com o bloco de entrega e o hook `bun-verify` | 135/150 (90%) |

O bloco de entrega zerou duas falhas de relato: não mostrar a saída do `bun test` e do `tsc`, e entregar o review fora de formato. O hook não mudou a nota. Ele fica porque, no uso real, ninguém encerra uma sessão com testes ou tipos quebrados sem saber.

Três falhas se repetiram em todas as rodadas. Cada uma foi corrigida na skill e medida de novo em 3 execuções do seu caso:

| Skill | Falha | Antes | Depois |
|---|---|---|---|
| `drizzle-zod` | o corpo da criação aceitava `published` | 0 de 3 | 3 de 3 |
| `elysia-schema` | parsing manual (`Number(query.page)`) ficava no handler | 1 de 3 | 3 de 3 |
| `elysia-build` | a suíte dependia da ordem dos testes | 0 de 3 | 3 de 3 |

### Resultados dos agentes de backend (2026-11-04)

Medidos num monorepo de teste com o mesmo fluxo que os agentes assumem (`packages/core` ← `apps/api` ◄┈ `type App` ┈ `apps/admin`). O teste trazia uma violação plantada: o admin importava a API como valor. A tarefa foi um CRUD de usuários: `GET`, `POST` (201, 409, 422) e `DELETE` (204, 404).

| Etapa | Agente | Resultado |
|---|---|---|
| Build, 1ª rodada | `backend-build` | Seguiu as camadas: tabela, migração gerada, contrato `drizzle-zod` e `onConflictDoNothing` no e-mail. 29 testes passando com `--randomize`. US$ 2,35 |
| Review | `backend-review` | **request changes**. High: o ponto de entrada do `@acme/api` abria a conexão no import. Low: e-mail sem diferenciar maiúsculas só no contrato; 400 e 500 não declarados. US$ 0,39 |
| Auditoria | `monorepo-audit` | Achou a violação plantada (S0), o mesmo efeito colateral (S4), o Elysia sem `overrides` (MONO-04), a falta de CI (MONO-11) e o `createSelectSchema` publicando a tabela inteira (S8). US$ 1,16 |
| Build, 2ª rodada | `backend-build` | Com duas regras novas: entrada de pacote sem efeito colateral e `.pick` no contrato de resposta. O `@acme/api` passou a importar **sem** `DATABASE_URL`, o bootstrap foi para `server.ts` e a resposta virou um `.pick`. 33 testes passando. US$ 2,82 |

Roteamento: os pedidos de criar e de auditar foram para o agente certo. Outros três a sessão principal resolveu sozinha, porque o projeto de teste não tinha o que o pedido supunha. Num deles, a rota a corrigir ainda não existia. Em nenhum caso houve troca de agente.

### `tlc-spec-driven`

O autoteste da skill (`scripts/selftest.py`) passa: as gates mataram os 24 mutantes, e os testes de controle e de ferramentas passaram. O fluxo completo ainda não foi testado numa feature real.

## Limitações conhecidas

- **Assuntos citados que o pacote não cobre:** migração de Node para Bun (`bun-migrate`), política de cache HTTP (`http-cache`), e a escolha do nível de teste e a saúde da suíte como sistema (`test-design`, `test-review`, `test-diagnose`). As descrições dizem que não são cobertos aqui.
- **Agentes de build e worktree:** sem git, ou num repositório sem nenhum commit, eles não iniciam.
- **Agent teams:** não usados ainda. A `tlc-spec-driven` roda em sessão única, com subagents; a versão em time (pesquisadores em paralelo no Design, juízes em paralelo na verificação) aguarda um teste.

## Origem e licenças

Adaptado de [tc96-marketplace](https://github.com/gblsmlo/tc96-marketplace) (v0.16.0, MIT), da skill oficial [feature-sliced-design](https://github.com/feature-sliced/skills) (MIT) da [tlc-spec-driven](https://github.com/tech-leads-club/agent-skills) do Tech Lead's Club (CC-BY-4.0, de Felipe Rodrigues) e das skills `conventional-commit` e `gh-cli` do [GitHub Awesome Copilot](https://github.com/github/awesome-copilot) (MIT). Cada base de conhecimento em `.claude/docs/` tem um `README.md` com a origem, o commit e o que foi alterado.
