# tc96-claude

Agentes, skills e hooks do Claude Code para monorepos TypeScript com Bun: backend em Elysia e Drizzle, clientes React consumindo a API pelo Eden, e escritores de design docs.

```
database  ◄──  packages/core/<domínio>  ◄──  apps/api  ◄┈┈ type App ┈┈  apps/admin
(Postgres)     tabela, contrato, funções    módulo Elysia     cliente React via Eden
```

Os agentes assumem esse fluxo. Se o repositório já decidiu outro layout, seguem o do repositório.

## Início rápido

### Skills: plugin `tc96`

As skills são entregues como o plugin `tc96` e aparecem como `tc96:<nome>` (por exemplo `tc96:react-bundle`). Os agentes, hooks e docs continuam pelo CLI ou pelo `install.sh`, abaixo.

```bash
claude plugin marketplace add gblsmlo/tc96-claude        # ou o caminho de um clone local
claude plugin install tc96@tc96-claude                     # escopo do usuário
claude plugin install tc96@tc96-claude --scope project     # o time inteiro, pelo .claude/settings.json do projeto
```

- Com o marketplace adicionado a partir de um clone local, as edições valem na próxima sessão ou com `/reload-plugins`.
- O plugin não traz agentes nem servidores MCP: só as skills, as notas em `docs/` e os scripts delas.

### CLI (npx): agentes, hooks e permissões

Sem clonar nada. O repositório é privado, então o `npx` precisa de acesso por SSH ao GitHub.

```bash
npx github:gblsmlo/tc96-claude list                                  # o que existe
npx github:gblsmlo/tc96-claude install --agents                     # global, todos os agentes
npx github:gblsmlo/tc96-claude install --agents=architect,backend-builder
npx github:gblsmlo/tc96-claude install --local --agents              # no projeto atual
```

Sem nenhuma seleção, o `install` não instala nada. O `settings.json` e o MCP só são tocados se você pedir.

| Opção | Efeito |
|---|---|
| `--agents[=a,b]` | agentes, todos ou os nomeados |
| `--settings` | mescla as permissões do pacote no `settings.json`, com cópia de segurança datada ao lado |
| `--mcp` | registra o `chrome-devtools`: no escopo do usuário (global) ou no `.mcp.json` (local) |
| `--global` | instala em `~/.claude` (padrão) |
| `--local` | instala em `./.claude` do projeto atual, e acrescenta `.claude/worktrees/` e `.claude/settings.local.json` ao `.gitignore` |
| `--target <dir>` | outro destino para a pasta `.claude` |
| `--link` | cria symlinks em vez de copiar; só global, e só com um clone fixo (não com o cache do `npx`) |
| `--no-support` | não instala `hooks`, `docs` e `referencias` |
| `--force` | substitui o que já existe no destino |
| `--dry-run` | mostra o que faria e não altera nada |

- Por padrão copia os arquivos. Um nome que já existe no destino é pulado e listado; para atualizar, rode de novo com `--force`.
- `hooks`, `docs` e `referencias` vão junto com os agentes, porque eles os usam. Use `--no-support` para não levar.
- `--skills` não existe mais: o comando falha e mostra como instalar o plugin.
- Links quebrados de instalações antigas em `agents/` são removidos.
- Precisa de Node 20 ou mais. Não precisa de `jq`.

### Script (install.sh)

Clone uma vez, numa pasta fixa:

```bash
git clone git@github.com:gblsmlo/tc96-claude.git ~/www/tc96-claude
cd ~/www/tc96-claude
```

### Global: você, em todos os projetos

```bash
./install.sh global
```

- Cria symlinks em `~/.claude/` (agentes, `hooks`, `docs`, `referencias`) apontando para o clone. Não mova o clone depois.
- Remove os links de skills que instalações antigas criaram em `~/.claude/skills/`, porque o plugin as entrega e elas apareceriam duas vezes.
- Mescla as permissões do pacote no `~/.claude/settings.json`. O original fica em `settings.json.bak`.
- Registra o servidor MCP `chrome-devtools` no escopo do usuário.
- Nada é sobrescrito: um nome que já existe em `~/.claude/` é pulado e listado.

### Projeto: o time inteiro, pelo git do projeto

```bash
./install.sh project ~/caminho/do/projeto
```

- Copia a `.claude/` do pacote para o projeto, menos o `settings.json` e as skills (que vêm do plugin). Arquivos com o mesmo nome são sobrescritos.
- Mescla permissões no `.claude/settings.json` e o servidor MCP no `.mcp.json`, sem duplicar.
- Acrescenta `.claude/worktrees/` e `.claude/settings.local.json` ao `.gitignore`.
- Depois, commite `.claude/`, `.mcp.json` e `.gitignore` no projeto.

### Atualizar e desinstalar

```bash
git pull --ff-only && ./install.sh global              # ou: ./install.sh project <dir>
./install.sh uninstall                                 # remove links e o MCP do usuário
```

O `uninstall` mantém as permissões mescladas. Para tirá-las, restaure `~/.claude/settings.json.bak`.

### Em cada projeto

- Aceite o diálogo de confiança na primeira vez que abrir o Claude Code no projeto. Sem isso, os hooks não rodam.
- Na instalação global, ponha `.claude/worktrees/` no `.gitignore` do projeto.
- Para o `storybook-check`, o projeto precisa do script `storybook` no `package.json` (porta 6006) ou de um `.claude/launch.json`:

  ```json
  { "version": "0.0.1", "configurations": [
    { "name": "storybook", "runtimeExecutable": "bun", "runtimeArgs": ["run", "storybook"], "port": 6006 } ] }
  ```

### Pré-requisitos

O `install.sh` precisa de `git` e `jq`, e avisa no fim quais ferramentas opcionais faltam.

| Ferramenta | Para quê | Sem ela |
|---|---|---|
| Claude Code (testado na 2.1.318) | tudo | nada funciona |
| `git`, com ao menos um commit no repositório | `qa-test-builder`, que roda num worktree | o `qa-test-builder` não inicia |
| `jq` | hooks | os hooks não leem a entrada |
| `python3` | checagens estáticas, hook `git-commit-check` | o `git-ship` não commita |
| `rg` (ripgrep) | sondas das skills React, TanStack e Tailwind | as sondas pulam essas buscas |
| `bun` e `typescript` no projeto | hook `bun-verify` e scanners das skills | o hook sai em silêncio |
| `biome.json` e `@biomejs/biome` no projeto | hook `biome-format` | o hook não faz nada |
| `@playwright/test` com navegadores (`bunx playwright install`) | skills `playwright-*` | as sondas não rodam a suíte |
| Google Chrome e Node ≥ 20.19 | skill `chrome-devtools` e agente `storybook-check` | a skill avisa que o servidor não conectou |

### Conferir

```bash
claude mcp get chrome-devtools        # Status: ✔ Connected (instalação com MCP)
```

No Claude Code, pergunte "quais agentes e skills você tem?".

## Como usar

### No CLAUDE.md ou AGENTS.md

Cole este bloco no `CLAUDE.md` ou `AGENTS.md` do projeto (ou no `~/.claude/CLAUDE.md`, na instalação global). Ele diz ao Claude qual agente chamar em cada etapa:

```markdown
## Agents (tc96-claude)

- Find code before acting with `frontend-explore`.
- Create or change code through a builder: `backend-builder` for `packages/core`,
  `packages/infra` and `apps/api`; `frontend-builder` for client screens (Feature-Based); `frontend-ui-builder` for the UI kit and its stories.
- After each builder, get a verdict in a fresh context from the matching review
  agent (`backend-review`, `frontend-review`). Apply
  the fixes through the builder.
- Commit and open PRs through `git-ship`: it runs the project's `check` and
  `test` scripts before pushing and the title is a Conventional Commits
  header. Do not look for a template in `.github/`.
- Write a decided document through `doc-writer` (ADR, epic, feature, story,
  tasks, bug, PR) or `doc-writer-deep` (PRD, spec). Decide the content in the
  conversation first.
- Validate a UI change that has stories with `storybook-check`.
- Before a large delivery, audit with `monorepo-audit` or `frontend-audit`.
```

### Fluxos

- Feature frontend: `frontend-explore` levanta o contexto, `frontend-ui-builder` faz os componentes base, `frontend-builder` monta a tela, `frontend-review` dá o veredito.
- Domínio novo: `architect` planeja camadas e contrato, `backend-builder` escreve core e API, `backend-review` revisa, `frontend-builder` consome com `import type { App }`.
- Issue do board até o PR: `/tc96:delivery <issue>`. Uma delivery é uma issue e roda numa única sessão: abra a sessão no repositório alvo em modo auto (`claude --permission-mode auto`) e retome sempre a mesma (`claude --resume <id>`; o id fica no `run.md`). Para os subagents não pedirem permissão de board e e2e, rode uma vez `./install.sh project <repo>`, que junta o allow-list ao `.claude/settings.json` do alvo. Os guias dizem para que serve cada etapa e como é um bom resultado, sem passo a passo; seis regras nunca cedem. Você para só duas vezes: na aprovação do contrato (com as perguntas que são suas), antes de qualquer código, e no merge. O push e o PR saem sozinhos, prontos para revisão, e em rascunho só quando há quebra de contrato, mudança da feature ou mudança de versão. Tudo fica dentro do repositório alvo: um `plan.md` por entrega em `.specs/<board_id>/` e o código em `.claude/worktrees/<board_id>`, fora do git. Uma issue que aparece nas tarefas de uma delivery continua nessa delivery. Desenho da esteira em [.claude/docs/factory/esteira-engenharia.html](.claude/docs/factory/esteira-engenharia.html).
- Processo tc96 em três pilares (research, intake, delivery), topologia de agentes, camadas e artefatos: [gblsmlo/tc96-handbook](https://github.com/gblsmlo/tc96-handbook).
- Do código ao PR: peça o review a quem não escreveu o código, depois "commite e abra o PR" para o `git-ship`. Sem veredito, o PR abre como rascunho.
- Storybook: "confira o Button no Storybook, claro e escuro". Um Storybook seu já aberto é reaproveitado e não é derrubado.
- Documentos: decida na conversa e peça o documento. Sem decisão, o escritor devolve `blocked` com as perguntas.
- Saúde: `frontend-audit` ou `monorepo-audit` antes de uma entrega grande ou a cada sprint.

## O que vem no pacote

### Agentes

| Agente | Use quando | Modelo · esforço | Edita? |
|---|---|---|---|
| `frontend-explore` | localizar código antes de agir | haiku · low | não |
| `frontend-builder` | criar ou mudar telas: estrutura, rotas, dados via Eden, estado e forms, Feature-Based | opus · high | sim |
| `frontend-ui-builder` | componentes visuais base, variantes, acessibilidade e stories | sonnet · high | sim |
| `frontend-review` | veredito num diff frontend | sonnet · high | não |
| `frontend-audit` | saúde do frontend inteiro | opus · xhigh | não |
| `architect` | dono da organização do código e do plano técnico: capacidade, fluxo de entrada a saída, superfície pública, posicionamento por feature, contrato em código, indicadores e tradeoffs | opus · high | só o plano e os arquivos de contrato |
| `backend-builder` | implementa o plano do `architect`: regras e use-cases em `packages/core`, tabela, migration e store em `packages/infra/database`, clients de provider em `packages/infra/<provider>` e as rotas em `apps/api`; mantém o OpenAPI, os spans e os próprios testes unit e integration | opus · high | sim |
| `backend-review` | veredito num diff de backend | sonnet · high | não |
| `monorepo-audit` | camadas do monorepo inteiro e o que o CI garante | opus · xhigh | não |
| `doc-writer` | ADR, epic, feature, story, tasks, bug ou PR já decididos | haiku · medium | só o documento |
| `doc-writer-deep` | PRD ou spec técnica já decididos | sonnet · high | só o documento |
| `storybook-check` | validar UI no Storybook, subindo o servidor só quando precisa | sonnet · medium | não |
| `code-search` | dentro do `delivery`, na etapa Plan: lê o código que existe (estrutura, o que cada serviço faz, como funciona, de que depende, como roda, testes que cobrem, conceitos de domínio, histórico), roda os testes do escopo e aponta débito técnico como decisão; nunca desenha | sonnet · medium | só o próprio relatório |
| `docs-search` | dentro do `delivery`, na etapa Plan: lê documentação, ADRs, trabalho anterior e referências (web e docs oficiais), e escreve o problema de negócio, os conceitos de domínio e as decisões em vigor; nunca desenha | sonnet · medium | só o próprio relatório |
| `qa-test-builder` | dentro do `delivery`: testes de aceitação das regras de negócio, a partir do `## Contract` do `plan.md`, sem ver a implementação nem o comportamento atual do código | sonnet · high | só testes de aceitação |
| `board-sync` | dentro do `delivery`: espelha no board o estado local da execução | haiku · low | só o board |
| `delivery-plan` | dentro do `delivery`, na etapa Plan: tenta provar que cada afirmação em que o contrato se apoia está errada, sem ver a conversa nem outros agentes | opus · high | não |
| `claim-challenger` | tenta provar que uma afirmação ou um achado está errado, sem ver a conversa nem outros agentes; no `delivery`, do Builder em diante (plano técnico, teste vermelho na junção, achados dos gates) | opus · high | não |
| `factory-verifier` | dentro do `delivery`: julga se cada teste de aceitação falharia com a regra falsa e aponta asserções frouxas | opus · medium | só o `verification.md` |

### Skills

| Família | Skills |
|---|---|
| Fábrica full-stack | `fullstack` (de uma ideia de 1 a 4 frases a um app rodando, em sprints: Planner escreve a especificação de produto, Generator constrói uma funcionalidade por sprint organizada por capacidade, Evaluator testa com Playwright e reprova a sprint quando um critério fica abaixo do mínimo; contrato por sprint, comunicação por arquivos em `.specs/fullstack-<slug>/`; `/tc96:fullstack <ideia>`) |
| Entrega por issue (grupo) | `delivery-group` (uma issue do board até o PR com três papéis, planner, builder e tester, em sprints com gate por script; contrato aprovado pela pessoa, checks escritos antes do código, comunicação por arquivos em `.specs/<board_id>/`; `/tc96:delivery-group <issue>`) |
| Entrega por issue (solo) | `delivery-solo` (uma issue pequena com um único agente fullstack, testes antes do código e prova rodada pelo orquestrador; escala para `delivery-group`; `/tc96:delivery-solo <issue>`) |
| Arquitetura | `arch-monorepo`, `arch-app`, `feature-scaffold` (o boilerplate de uma capability no admin TanStack Start: `server/`, `api/`, uma página por estado, rotas em pasta, testes e `test-cases/`) |
| React | `react-developer`, `react-structure`, `react-review`, `react-audit`, `react-hook`, `react-form`, `react-best-practices`, `react-bundle`, `react-security` |
| TanStack | `tanstack-router`, `tanstack-query`, `tanstack-review`, `collection-loading` (uma rota de coleção do admin que bloqueia no loader passa a mostrar linhas skeleton: métrica e baseline antes, padrão nas camadas da `feature-scaffold`, medição com Playwright, validação independente) |
| Tailwind e Storybook | `tailwind-build`, `tailwind-review`, `storybook-write` |
| Drizzle | `drizzle-query`, `drizzle-mutation`, `drizzle-zod`, `drizzle-review` |
| Zod | `zod` (Zod 4: schemas, erros, inferência de tipos; vendorizada de [secondsky/claude-skills](https://github.com/secondsky/claude-skills), MIT) |
| Elysia | `elysia-build`, `elysia-schema`, `elysia-eden`, `elysia-openapi`, `elysia-diagnose` |
| Bun | `bun-workspace`, `bun-runtime`, `bun-test-build`, `bun-test-review`, `test-scope` (testes locais por escopo: `bun run test:scope <pasta>`) |
| Gestão de testes | `test-management` (árvore área → feature → cenário, matriz critério → prova, auditoria dos casos; `tc96:test-management`) |
| Design de teste | `test-design` (antes de escrever o teste: o nível mais baixo que prova a regra e os casos por técnica — valor limite, classes inválidas, tabela de decisão, transição inválida; `tc96:test-design`) |
| HTTP | `http-contract`, `http-review`, `http-diagnose` |
| Playwright | `playwright-build`, `playwright-review`, `playwright-diagnose` |
| Navegador | `chrome-devtools` |
| Design docs | `doc-prd`, `doc-spec`, `doc-adr`, `doc-epic`, `doc-feature`, `doc-story`, `doc-tasks`, `doc-bug` |
| Git e GitHub | `conventional-commit`, `gh-cli`, `git-ship` (commit e PR para humano ou agente, `--auto-approve`) |
| CI | `ci` (auditoria e plano de CI no GitHub Actions: jobs por mudança em paralelo, review por agente via label, prova local com actionlint, zizmor e act; `tc96:ci`) |
| Boards | `board-gh`, `board-multica` |
| Fábrica | `delivery` (`/tc96:delivery <link ou id da issue>`: Plan, Builder, Validation and Review e Delivery, numa única sessão por delivery, com um `plan.md` por entrega) |

As skills entram pela descrição: basta pedir a tarefa. As bases de conhecimento ficam em `.claude/docs/` e `.claude/referencias/`.

### Hooks

Detalhes em [`.claude/hooks/README.md`](.claude/hooks/README.md).

- `biome-format.sh`: formata o arquivo editado e devolve os diagnósticos que sobraram.
- `bun-verify.sh`: roda `tsc --noEmit` e `bun test` antes de encerrar e impede o encerramento se falharem.
- `playwright-check.sh`: roda o autocheck de 12 itens em cada teste Playwright editado.
- `git-commit-check.py` (dentro da skill `conventional-commit`): barra commits com segredos ou mensagem fora de Conventional Commits.
- `storybook-server.sh`: derruba o Storybook que o `storybook-check` subiu.

### Permissões

- Liberadas: as skills e os scripts delas, leitura do git e do `gh`, `tsc`, `biome`, `bun test` e `bun run check`/`lint`/`test`.
- Push só com branch explícita e com confirmação.
- Bloqueados: push para `main`/`master`, `--force`, apagar no remoto, `git reset --hard`, `git clean`, `git stash`, `rm -rf`, leitura de `.env` e regravar snapshots do Playwright.
- Os bloqueios valem também para você no Claude Code. Quando precisar, rode o comando com `!` no prompt.

## Evals

As skills Drizzle, Elysia e Bun trazem casos em `.claude/skills/<skill>/evals/`:

```bash
claude plugin eval .claude/skills/elysia-build --scaffold --allow-tools Bash Write Edit --trust-plugin --no-publish --runs 1
```

Resultado em 2026-11-04, 18 casos Drizzle e Elysia, sonnet, uma execução por caso:

| Rodada | Critérios atendidos |
|---|---|
| Sem as skills | 108/150 (72%) |
| Com as skills | 128/150 (85%) |
| Com o bloco de entrega | 135/150 (90%) |
