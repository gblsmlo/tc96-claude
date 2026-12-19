---
description: "O hook playwright-check: roda o autocheck de 12 itens da playwright-build em cada teste Playwright editado e devolve os IDs PW-*."
---

# playwright-check

Script: [`.claude/hooks/playwright-check.sh`](../../../hooks/playwright-check.sh)

Depois de cada edição de um teste Playwright, roda naquele arquivo o autocheck de 12 itens da `playwright-build` ([`autoverificar.sh`](../../../skills/playwright-build/scripts/autoverificar.sh)). Cada item ✗ volta para o Claude com o ID `PW-*` e as linhas, enquanto o arquivo ainda está aberto, e não só depois da entrega.

**Por que existe:** no teste da `playwright-build` no monorepo, a primeira execução entregou sem rodar o autocheck. Quando ele foi rodado depois, deu 11/12, com o `PW-EXP-01` falhando. Com o bloco de entrega, o agente passou a rodar o autocheck, mas ainda não citava os IDs. O hook tira essa etapa da memória do agente.

## Quando roda

- **Evento:** `PostToolUse`, com o matcher `Edit|Write|MultiEdit`.
- **Onde está ligado** (frontmatter): skills `playwright-build` e `playwright-diagnose`. A `playwright-review` é só leitura e não precisa dele.
- Nas skills, o comando no frontmatter procura o script, nesta ordem, em `$CLAUDE_PROJECT_DIR/.claude/hooks` (pacote no projeto) e `$CLAUDE_PLUGIN_ROOT/hooks` (plugin `tc96`). Se não achar em nenhum, sai com 0.

## O que faz

1. Lê o caminho do arquivo no JSON do evento.
2. Age só em um **teste Playwright**:
   - extensão `.ts`, `.tsx`, `.js` ou `.mjs`, fora de `node_modules` e `.git`;
   - nome terminando em `.spec`, `.test` ou `.e2e`, **ou** conteúdo que importa `@playwright/test`. Por isso fixtures e page objects também entram;
   - o próprio `playwright.config.*` fica de fora: não tem código de teste;
   - e um `playwright.config.ts`, `.js` ou `.mjs` numa pasta acima. Um `*.spec.ts` de `bun test` num projeto sem Playwright fica de fora.
3. Se o conteúdo é igual ao da última verificação desse arquivo, não faz nada. Os hashes ficam em `${TMPDIR:-/tmp}/claude-playwright-check/`.
4. Roda o `autoverificar.sh` no arquivo, a partir da pasta do `playwright.config`. Tira as cores e pega só os itens ✗, com as linhas de detalhe.
5. **Tudo ✓:** silêncio. **Algum ✗:** devolve uma mensagem `decision: "block"` como esta:

```
The playwright-build self-check flags /repo/e2e/users.e2e.ts. Fix each item, or justify the ones that stay in your Delivery block (cite the PW-* ID):
 2. ✗ no assertion reads a value before asserting  (PW-EXP-01)
      3:  expect(await page.locator('tr').count()).toBe(3)
12. ✗ test/expect come from the project module  (PW-FIX-05)
      1:import { test, expect } from '@playwright/test'
```

Essa é a saída real de um spec de 4 linhas.

O "justify" é intencional. Um item que o teste precisa manter (por exemplo, um `waitForTimeout` documentado num mock de relógio) não força uma reescrita: basta ficar no bloco de entrega com o ID.

## Requisitos

`bash`, `jq`, `sha256sum`, `awk`, `sed` e **`rg` (ripgrep)**, que o autocheck usa. Sem `rg`, o hook sai em silêncio e registra o motivo no log.

## Depuração e teste manual

```bash
PLAYWRIGHT_CHECK_LOG=/tmp/pw-check.log claude
echo '{"tool_input":{"file_path":"'"$PWD"'/e2e/users.e2e.ts"}}' | .claude/hooks/playwright-check.sh
```

Para repetir a verificação sem editar o arquivo, apague a entrada dele em `${TMPDIR:-/tmp}/claude-playwright-check/`.

**Casos testados (8/8):**
- spec com problema → bloqueia citando `PW-EXP-01`;
- mesmo conteúdo outra vez → silêncio;
- spec limpo → silêncio;
- sem `playwright.config` → silêncio;
- arquivo que não é teste → silêncio;
- page object com `waitForTimeout` → `PW-CORE-05`;
- JSON malformado → silêncio;
- arquivo reeditado → reportado de novo.

**Falsos positivos corrigidos depois da medição:** na primeira execução com o hook, o item 12 (`PW-FIX-05`) acusou o `playwright.config.ts` (`import { defineConfig }`) e o módulo `e2e/fixtures.ts`. Esses dois têm que importar de `@playwright/test`. A causa: o `rg` ignora o filtro `-g` quando recebe o arquivo pelo caminho. Agora o item 12 só vale para arquivos `.spec`, `.test` e `.e2e`, e o hook pula o config.

## Regra irmã: snapshots não são regravados

No `.claude/settings.json`, a lista `deny` bloqueia `--update-snapshots` e o `-u` do `playwright test`. Regravar as imagens de referência é o jeito mais silencioso de fazer um teste visual errado passar. Quem regrava é uma pessoa, depois de olhar a diferença, rodando o comando com `!` no prompt.

A regra compara o texto do comando inteiro. Um `echo` ou uma mensagem de commit que cite essas flags também é negado: use `git commit -F <arquivo>`.

## Limitações

- O autocheck é estático (lê o código com `rg`). Ele não roda o teste. Rodar o teste continua sendo trabalho da skill, e o resultado vai no bloco de entrega.
- Verifica o arquivo editado, não a suíte inteira. Para a suíte, use a `playwright-review`.
- Hooks de frontmatter só rodam em pasta confiável.
