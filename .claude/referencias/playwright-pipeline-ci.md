---
titulo: Playwright - Pipeline de CI
Link: https://playwright.dev/docs/test-sharding
tags:
  - playwright
  - testing
  - ci
  - github-actions
  - sharding
  - agent-context
source: "Documentação oficial do Playwright — Sharding, Reporters, Command line, Web server, Setting up CI; prática observada em vercel-labs/ui (.github/workflows, tests/*.config.ts, scripts/)"
verificado-em: 2026-12-04
---

# Playwright — Pipeline de CI

> Satélite de [Playwright](playwright.md). Começa onde a § 6 de [Playwright - Execução, Retries e CI](playwright-execucao-retries-e-ci.md) termina: aquela nota monta **um** workflow com shard e merge; esta decide **quanto** da suíte roda em cada evento, como a seleção é calculada, como o resultado chega a quem lê o PR e como uma suíte vermelha agendada não passa despercebida.

O caso de referência é o repositório `vercel-labs/ui` (Apache-2.0), verificado em 2026-12-04: 373 arquivos de spec, 26 projetos, três motores. As linhas citadas como `ui:<arquivo>:<linha>` são desse repositório.

---

## 1. O problema que esta nota resolve

A suíte inteira em todo push é o default do workflow gerado (§ 6.2 do satélite de execução) e é correta enquanto a suíte é pequena. Quando ela passa de alguns minutos, o custo cresce em três eixos ao mesmo tempo: minutos de Actions, fila de PR e ruído de flaky. As três saídas erradas mais comuns:

| Saída errada | O que custa |
| --- | --- |
| rodar menos browsers para sempre | o defeito de WebKit chega em produção |
| subir `retries` | flake vira custo permanente (`PW-RUN-03`) |
| desligar E2E no PR | o defeito chega no `main` e alguém descobre na sexta |

A saída certa é **dividir a suíte por evento**, sem perder cobertura no ciclo da semana.

---

## 2. Níveis por evento

| Evento | O que roda | Por quê |
| --- | --- | --- |
| PR | as specs **afetadas** pela mudança, no browser primário | o PR espera pelo mais lento dos jobs; a seleção mantém isso perto de um runner |
| PR com label (ex.: `engines`) | as afetadas também nos outros browsers | opt-in de quem sabe que tocou algo sensível a motor |
| push no branch padrão | as afetadas desde o commit anterior | cada commit fica testado contra o próprio diff |
| agenda noturna | os browsers secundários, a suíte inteira | defeito de motor aparece em até um dia |
| agenda semanal | tudo, em todos os projetos | rede de segurança: nada fica mais de sete dias sem rodar |
| `workflow_dispatch` | o nível escolhido num `choice` | reproduzir um nível sem esperar a agenda |

O desenho do `vercel-labs/ui`: um único `ci.yml` com `on: [push, pull_request, workflow_dispatch, workflow_call]` e um job `plan` que escreve o nível e a matriz de shards como saída JSON (`ui:.github/workflows/ci.yml:152-188`). `nightly.yml` e `weekly.yml` só chamam o `ci.yml` com `suite:` (`ui:.github/workflows/nightly.yml:55-61`, `weekly.yml:22-24`). Um workflow, vários níveis: a lógica do pipeline não se duplica.

```yaml
plan:
  outputs:
    suite: ${{ steps.plan.outputs.suite }}
    shards: ${{ steps.plan.outputs.shards }}
  steps:
    - id: plan
      run: |
        # pull_request → affected · push → affected · schedule → nightly/full
        echo "suite=$SUITE" >> "$GITHUB_OUTPUT"
        echo "shards=[{\"engine\":\"chromium\",\"shard\":1,\"shards\":4}, …]" >> "$GITHUB_OUTPUT"
e2e:
  needs: plan
  if: needs.plan.outputs.shards != '[]'
  strategy:
    fail-fast: false
    matrix:
      include: ${{ fromJSON(needs.plan.outputs.shards) }}
```

**Os browsers secundários rodam só a camada em que o motor importa.** No `vercel-labs/ui`, WebKit e Firefox rodam só o projeto `web`, porque o comportamento mora no core e toda falha de WebKit até então falhou igual em react, vue e web (`ui:tests/playwright.config.ts:81-92`). Num app comum, o equivalente é rodar os secundários só nas jornadas críticas (`@smoke`), não na matriz inteira.

---

## 3. Seleção afetada

### 3.1 O que `--only-changed` vê

> "Only run test files that have been changed between 'HEAD' and 'ref'. Defaults to running all uncommitted changes. Only supports Git." — [Command line](https://playwright.dev/docs/test-cli)

Um teste E2E não importa o código do app: ele abre uma URL servida pelo `webServer`. Uma mudança em `apps/web/src/checkout/` não altera nenhum arquivo de teste, e `--only-changed` não seleciona nada. A flag serve para o laço local de quem está escrevendo specs; **não é** a seleção de um PR que mexe no app (`PW-CI-02`).

### 3.2 O mapa caminho → specs

A seleção afetada precisa de um mapa explícito do código do app para as specs, e de uma regra de fallback:

| A mudança toca… | Roda |
| --- | --- |
| uma feature com specs mapeadas | as specs dessa feature |
| uma spec, fixture ou page object | essa spec, e as que importam o helper |
| código compartilhado (importado por mais de N features) | o projeto inteiro |
| `playwright.config.*`, lockfile, workflow, setup action | o projeto inteiro |
| um caminho que o mapa não conhece | o projeto inteiro — **nunca** zero specs |
| só comentário ou formatação | nada |

O `vercel-labs/ui` calcula o mapa pelo grafo de imports reverso dos pacotes e pelo nome da spec (`menu.spec.ts` ↔ componente `menu`), sobe para o projeto inteiro quando um módulo tem mais de `sharedThreshold` importadores e ignora diffs só de comentário (`ui:scripts/affected-specs.mjs:14-31`, `:47-48`). Para um monorepo por feature, a convenção mais barata é a pasta: `apps/web/src/features/<f>/**` → `e2e/<f>/**`.

### 3.3 Quantos runners

A seleção também decide o tamanho da matriz: o script estima o tempo da seleção e pede um runner a cada ~6 minutos de teste, com fatores medidos (um teste de WebKit/Firefox ≈ 2× Chromium) (`ui:scripts/affected-specs.mjs:51-60`). Um PR que toca um componente pega um runner; um que toca código compartilhado pega alguns. A matriz sai como JSON para `fromJSON` (`ui:.github/workflows/ci.yml:219-231`).

### 3.4 A base da comparação

| Evento | Base |
| --- | --- |
| `pull_request` | `origin/<base_ref>` |
| `push` | `github.event.before` — o commit em que o branch estava antes do push |
| primeiro push do repositório | `before` vem com zeros; cair para `origin/main` |

O plano resolve a base para um SHA e passa o SHA aos runners, para que um push no branch base durante a execução não mude o plano no meio (`ui:.github/workflows/ci.yml:214-231`). Requer `fetch-depth: 0` no checkout do plano.

---

## 4. Shards, relatório e o que o PR mostra

### 4.1 Shards com motores diferentes

Shards de motores diferentes compartilham números (`chromium 1/4` e `webkit 1/2`). O nome do blob precisa carregar o motor, senão o download com `merge-multiple: true` sobrescreve um com o outro:

```yaml
env:
  PLAYWRIGHT_BLOB_OUTPUT_NAME: report-${{ matrix.engine }}-${{ matrix.shard }}.zip
```

`PLAYWRIGHT_BLOB_OUTPUT_NAME` é a variável documentada do reporter `blob` ([Reporters](https://playwright.dev/docs/test-reporters)); uso em `ui:.github/workflows/ci.yml:283-285`.

### 4.2 Merge em mais de um formato

> "Which report to produce. Can be multiple reporters separated by comma." — [Sharding](https://playwright.dev/docs/test-sharding)

```bash
PLAYWRIGHT_JSON_OUTPUT_NAME=results.json npx playwright merge-reports --reporter html,json all-blob-reports
```

O `html` é para quem baixa o artefato; o `json` é para o passo seguinte escrever o resumo.

### 4.3 O resumo no job

Ninguém baixa artefato para saber o que falhou. O passo depois do merge lê o JSON e escreve em `$GITHUB_STEP_SUMMARY`:

1. a contagem: passou, falhou, flaky, pulado (`report.stats`);
2. os testes que falharam, com `[projeto] arquivo:linha › título`;
3. os **flaky** — passaram numa retry — listados à parte;
4. os arquivos de spec mais lentos, com a fração do tempo total.

E emite `::warning file=<spec>,line=<n>,title=Flaky test::<nome>` para cada flaky: a anotação aparece na linha do teste, no diff do PR (`ui:scripts/ci-report-summary.mjs:1-3`, `:88-92`). Sem isso, flaky é verde e some (`PW-RUN-03`). Para reprovar o job quando houver flaky, a flag é `--fail-on-flaky-tests` — "Fail if any test is flagged as flaky (default: false)." ([Command line](https://playwright.dev/docs/test-cli)).

### 4.4 Tempo do shard

`globalTimeout` abaixo do `timeout-minutes` do job: o shard que roda longo para sozinho e o relatório ainda lista o que passou, o que falhou e o que não rodou. Com o job morto pelo Actions, o blob não é escrito e o merge perde aquele shard inteiro (`ui:tests/playwright.config.ts:149-151`: 25 min para um job de 30).

### 4.5 Equilibrar a divisão

O shard divide por contagem de testes (com `fullyParallel`, `PW-RUN-01`). Um arquivo que só **pula** num projeto conta como teste e desequilibra a divisão: ele deve sair do projeto por `testIgnore`, calculado antes (`ui:tests/fixture-files.ts:1-9`, `:28-42`). O alvo de tempo por shard (~15 min) é recalibrado pela duração dos shards no relatório unido (`ui:.github/workflows/ci.yml:167-169`).

---

## 5. Um check obrigatório só

O branch protegido exige checks **pelo nome do job**. Um job de matriz se chama `Playwright chromium 3/10`; quando a contagem muda para 12, o check exigido nunca mais aparece e o PR fica bloqueado — ou, pior, alguém tira a exigência. A solução é um job agregador com nome fixo:

```yaml
passed:
  name: CI passed
  if: always()
  needs: [plan, check, unit, e2e, e2e-report]
  runs-on: ubuntu-24.04
  steps:
    - env:
        RESULTS: ${{ join(needs.*.result, ' ') }}
      run: case " $RESULTS " in *" failure "* | *" cancelled "*) exit 1 ;; esac
```

`if: always()` é o que faz o agregador rodar quando um job de que ele depende falhou; sem ele, o agregador é pulado, e um check pulado não bloqueia (`ui:.github/workflows/ci.yml:370-394`). Um job pulado de propósito pelo nível (`skipped`) passa; só `failure` e `cancelled` reprovam.

---

## 6. Concorrência

| Evento | Grupo | Cancela o anterior? |
| --- | --- | --- |
| PR | `ci-<número do PR>` | sim — o push novo substitui o anterior |
| push no branch padrão, seleção afetada | `ci-<sha>` | **não** — cada push testa só o próprio diff; cancelar deixa aquele commit sem teste |
| label adicionado ao PR | `ci-<PR>-label-<nome>` | não cancela o push do mesmo PR |
| chamado por agenda | o nome do workflow chamador entra no grupo | agenda e push nunca se cancelam |

(`ui:.github/workflows/ci.yml:27-35`.)

---

## 7. Setup e servidor

### 7.1 Ação de setup composta

Um `.github/actions/setup/action.yml` com input `browsers`: vazio não instala browser nenhum (jobs de lint e unidade), `chromium` para o PR, `chromium webkit firefox` para o nível de motores (`ui:.github/actions/setup/action.yml:4-8`).

- A instalação roda **no pacote que declara `@playwright/test`** (`working-directory: tests`), para que a versão do browser bata com a do runner (`:44-48`).
- `--with-deps` puxa pacotes de apt de um espelho que às vezes trava. Cada tentativa recebe `timeout 240`, até três tentativas; depois de um timeout, matar o `apt-get` e esperar o lock do dpkg (`:49-62`).
- Os `.deb` baixados ficam em cache entre execuções, por chave de SO + browsers + lockfile (`:24-42`, `:64-69`).

### 7.2 O servidor que a suíte testa

```ts
webServer: {
  command: process.env.CI ? 'pnpm build && pnpm preview' : 'pnpm dev',
  reuseExistingServer: !process.env.CI,
}
```

Em CI, build de produção servido por `preview`: o dev server compila sob demanda, carrega centenas de módulos por página e reinicia perto do limite de memória. No `vercel-labs/ui`, um teste roda 1,5 a 4,5× mais rápido no build (`ui:tests/playwright.config.ts:152-162`), e a suíte de docs trocou o `next dev` por build porque páginas caíam no meio do teste (`ui:tests/docs.config.ts:10-15`). `reuseExistingServer: !process.env.CI` é o padrão da doc ([Web server](https://playwright.dev/docs/test-webserver)): em CI o servidor é sempre o do job.

A porta vem de uma variável (no caso de referência, `PLAYGROUND_PORT ?? "5300"`), para que duas sessões locais nunca compartilhem servidor (`ui:tests/playwright.config.ts:10-11`).

---

## 8. Suíte agendada vermelha

O GitHub avisa uma falha de workflow agendado **só a quem editou o workflow por último**. Uma suíte noturna vermelha passa semanas sem dono. O workflow reutilizável `scheduled-issue.yml` resolve (`ui:.github/workflows/scheduled-issue.yml:1-39`):

| Resultado | Issue "`<Workflow> suite is red`" aberta? | Ação |
| --- | --- | --- |
| vermelho | não | cria |
| vermelho | sim | comenta o novo resultado |
| verde | sim | fecha, com o link da execução |

E a agenda não retesta o mesmo commit: o job `changed` lê o SHA da última execução concluída da mesma agenda e pula se o branch não andou (`ui:.github/workflows/nightly.yml:19-50`). Execução manual sempre roda.

---

## 9. Portão de publicação

Quando o pipeline publica um pacote, **um subconjunto pequeno bloqueia** e a suíte inteira informa ao lado. No `vercel-labs/ui`, as specs `*.security.spec.ts` em todos os projetos do Chromium são `needs` do job `publish`; a suíte completa roda em paralelo e não segura o tarball (`ui:.github/workflows/release.yml:70-103`, `:139-141`).

---

## 10. Execução local: uma vaga por máquina

Várias sessões (pessoas, agentes) na mesma máquina rodando navegadores ao mesmo tempo deixam todas lentas e inventam flake. Um semáforo de arquivo resolve: `mkdir` atômico em `/tmp/<projeto>-test-slots/<n>`, o PID dentro, liberação no `trap EXIT`, e vaga de dono morto é retomada (`ui:scripts/test-slot.sh:1-38`). Os scripts locais de E2E passam por ele (`"test:pr": "bash scripts/test-slot.sh node scripts/affected-specs.mjs"`).

---

## 11. Regras — `PW-CI-01` a `PW-CI-12`

| ID | Regra |
| --- | --- |
| `PW-CI-01` | Suíte E2E que não cabe num runner **MUST** ter níveis por evento: PR e push rodam a seleção afetada no browser primário, os browsers secundários rodam em agenda, e a suíte inteira **MUST** rodar ao menos uma vez por semana. † |
| `PW-CI-02` | A seleção afetada de um PR **NEVER** depende só de `--only-changed`: a flag só vê arquivos de teste alterados, e mudança no app não altera teste. A seleção **MUST** mapear caminho do app para specs e cair para o projeto inteiro quando a mudança toca código compartilhado, config, lockfile, workflow ou um caminho sem mapa. † |
| `PW-CI-03` | O branch protegido **MUST** exigir um job agregador de nome fixo, com `if: always()`, que falha quando um job necessário terminou `failure` ou `cancelled`. Exigir job de matriz pelo nome **NEVER**. † |
| `PW-CI-04` | Matriz de shard **MUST** ter `fail-fast: false`, um blob por shard com nome que inclui o motor quando há mais de um (`PLAYWRIGHT_BLOB_OUTPUT_NAME`), e um job de merge com `if: !cancelled()`. † |
| `PW-CI-05` | O merge **MUST** produzir `json` além de `html`, e o pipeline **MUST** escrever no resumo do job os testes que falharam, os flaky e os arquivos mais lentos, com uma anotação `::warning` na linha de cada flaky. † |
| `PW-CI-06` | `globalTimeout` em CI **MUST** ser menor que o `timeout-minutes` do job do shard. † |
| `PW-CI-07` | A instalação de browser em CI **MUST** pedir só os browsers do job, a partir do pacote que declara `@playwright/test`, com limite de tempo por tentativa. `playwright install --with-deps` sem nome de browser **NEVER**. † |
| `PW-CI-08` | Em CI, o `webServer` **MUST** servir o build de produção do app, e `reuseExistingServer` **MUST** ser falso. Dev server em CI **NEVER**. † |
| `PW-CI-09` | PR **MUST** cancelar a execução anterior do mesmo PR. Push no branch padrão com seleção afetada **NEVER** cancela o push anterior: o grupo **MUST** incluir o SHA. † |
| `PW-CI-10` | Workflow agendado **MUST** manter uma issue aberta enquanto estiver vermelho e fechá-la no primeiro verde, e **MUST** pular o SHA que a mesma agenda já testou. † |
| `PW-CI-11` | Arquivo de spec que só pularia num projeto **MUST** sair do projeto por `testIgnore` quando a suíte roda com shard. † |
| `PW-CI-12` | Script local que abre browser **MUST** passar por uma vaga por máquina, para que sessões paralelas não rodem navegadores ao mesmo tempo. † |

Todas são **†**: a documentação do Playwright fornece as peças (shard, blob, `merge-reports`, as variáveis de saída, `webServer`), não o desenho do pipeline. O desenho vem da prática do `vercel-labs/ui` e pode ser discutido numa revisão.

---

## 12. Antipadrões

### 12.1 Exigir o job da matriz no branch protegido

```yaml
# ✗ required check: "Playwright 3/4" — a matriz vira 5 shards e o PR trava
```

(`PW-CI-03`)

### 12.2 `--only-changed` como seleção do PR

```yaml
# ✗ o PR muda o checkout inteiro e roda zero specs
- run: npx playwright test --only-changed=origin/main
```

(`PW-CI-02`)

### 12.3 Blob sem o motor no nome

```yaml
# ✗ webkit 1/2 e chromium 1/4 escrevem report-1.zip; o merge perde um
```

(`PW-CI-04`)

### 12.4 O job morre antes do relatório

```ts
// ✗ job com timeout-minutes: 30, globalTimeout ausente: o shard lento some do relatório
```

(`PW-CI-06`)

### 12.5 Agenda vermelha sem dono

Workflow noturno falhando há três semanas e ninguém sabe, porque o aviso foi para quem editou o YAML em março. (`PW-CI-10`)

### 12.6 `cancel-in-progress` no push do `main` com seleção afetada

Dois merges em sequência: o segundo cancela o primeiro, e as specs que só o primeiro tocou nunca rodam. (`PW-CI-09`)

---

## Relacionados

- [Playwright](playwright.md) — o hub; § 6 conta as famílias, § 7 diz o que carregar
- [Playwright - Execução, Retries e CI](playwright-execucao-retries-e-ci.md) — shard, retry, reporters e o workflow base; esta nota começa onde a § 6 dele termina
- [Playwright - Configuração e Projects](playwright-configuracao-e-projects.md) — `projects`, `webServer`, `testIgnore`
- [Playwright - Debug e Trace](playwright-debug-e-trace.md) — o que fazer com o trace que a retry gravou
- [Github Actions](github-actions.md) — o pipeline em volta

## Fontes consultadas

Verificadas em **2026-12-04**:

- [Sharding](https://playwright.dev/docs/test-sharding) — divisão por arquivo × por teste, blob, `merge-reports` com vários reporters
- [Reporters](https://playwright.dev/docs/test-reporters) — `PLAYWRIGHT_BLOB_OUTPUT_NAME`, `PLAYWRIGHT_JSON_OUTPUT_NAME`
- [Command line](https://playwright.dev/docs/test-cli) — `--only-changed`, `--fail-on-flaky-tests`
- [Web server](https://playwright.dev/docs/test-webserver) — `reuseExistingServer`
- `vercel-labs/ui` (Apache-2.0), branch `main` em 2026-12-04 — `.github/workflows/{ci,nightly,weekly,release,scheduled-issue}.yml`, `.github/actions/setup/action.yml`, `tests/{playwright,docs,browser-build}.config.ts`, `tests/fixture-files.ts`, `scripts/{affected-specs.mjs,ci-report-summary.mjs,test-slot.sh}`
