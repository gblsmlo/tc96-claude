---
description: "O hook bun-verify: roda tsc --noEmit e bun test antes de o Claude encerrar e barra o encerramento se falharem."
---

# bun-verify

Script: [`.claude/hooks/bun-verify.sh`](../../../hooks/bun-verify.sh)

Antes de o Claude encerrar, roda `tsc --noEmit` e `bun test` num projeto Bun com TypeScript e transforma o resultado em parte da resposta. Se as checagens falham, o encerramento é barrado com a saída. Se passam, o resumo vai para a seção "Checks run" do bloco de entrega.

## Quando roda

- **Evento:** `Stop`, quando o Claude (ou o subagente) está para terminar. O `timeout` do hook é de 900 s.
- **Onde está ligado** (frontmatter): as skills `drizzle-query`, `drizzle-mutation`, `drizzle-zod`, `elysia-build`, `elysia-schema`, `elysia-eden`, `elysia-openapi` e `elysia-diagnose`.
- Nas skills, o comando procura o script, nesta ordem, em `$CLAUDE_PROJECT_DIR/.claude/hooks` (pacote no projeto) e `$CLAUDE_PLUGIN_ROOT/hooks` (plugin `tc96`). Se não achar em nenhum, sai com 0.

## O que faz

1. Lê `cwd`, `session_id` e `stop_hook_active` no JSON do evento e entra no `cwd`.
2. Não faz nada quando:
   - não há `package.json`;
   - não há `bun` no PATH;
   - não há arquivos `.ts` ou `.tsx` (fora de `node_modules`, `.git` e `.claude`);
   - o código não mudou desde a última vez que passou.
3. "O código" é o hash de todos os `.ts` e `.tsx`. Mudou um arquivo, as checagens rodam de novo.
4. Roda `node_modules/.bin/tsc --noEmit` (limite de 300 s).
   - Sem `tsc` local, essa etapa é marcada como "skipped" e pede `bun install`.
5. Roda `bun test` (limite de 600 s), só se existir algum `*.test.ts(x)` ou `*.spec.ts(x)`.
   - **Monorepo com `workspaces`:** os passos 4 e 5 rodam só nos pacotes que a branch alterou (diff contra `origin/HEAD` mais os arquivos não rastreados). Cada pacote roda o seu script `typecheck`, ou `tsc --noEmit` se não tiver, e os seus próprios testes. Sem pacote alterado, não faz nada.
   - **Sem `timeout` na máquina** (macOS sem coreutils): usa `gtimeout` se existir, senão roda sem limite.
6. Devolve uma de três respostas:

| Resultado | O que o Claude recebe |
|---|---|
| tudo passou | um `block` único com as linhas para "Checks run" (`tsc -> clean`, `bun test -> N pass, 0 fail`). Depois disso, pode encerrar. |
| algo falhou | um `block` com a saída (até 30 linhas de cada), "attempt N of 3", pedindo para corrigir ou justificar no bloco de entrega. |
| falhou mais de 3 vezes seguidas | deixa encerrar, porque uma falha que o Claude não consegue corrigir não pode virar um loop infinito. |

## Estado

- Fica em `${TMPDIR:-/tmp}/claude-bun-verify/`, uma entrada por sessão e projeto. Guarda o hash que passou por último e o contador de falhas.
- Sem pasta gravável, o hook usa a proteção do próprio Claude Code: com `stop_hook_active` verdadeiro, deixa encerrar.

## Variáveis

| Variável | Padrão | Efeito |
|---|---|---|
| `BUN_VERIFY_MAX_FAILS` | `3` | quantos bloqueios seguidos por falha antes de liberar o encerramento |
| `BUN_VERIFY_LOG` | vazio | caminho de um log com uma linha por execução |

## Requisitos

`bash`, `jq`, `sha256sum`, `find`, `xargs` e `timeout`. No projeto: `bun` e `typescript` instalados (`bun install`).

## Teste manual

```bash
echo '{"cwd":"'"$PWD"'","session_id":"manual","stop_hook_active":false}' | .claude/hooks/bun-verify.sh
```

Rode de novo sem mudar nada: se tinha passado, agora não sai nada.

## Ligar em outro agente ou skill

Em uma skill do plugin:

```yaml
hooks:
  Stop:
    - hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/bun-verify.sh" ] && exec "$d/bun-verify.sh"; done; exit 0'''
          timeout: 900
```

## Limitações

- O `bun test` pega todo `*.spec.ts`, incluindo testes Playwright, que não rodam sob o Bun. Nomeie os testes E2E como `*.e2e.ts` (é o que o fixture do pacote faz) ou restrinja o `bun test` no `bunfig.toml`.
- Roda no projeto inteiro, não só nos arquivos alterados. Num monorepo grande, o tempo do Stop cresce com a suíte.
- Num monorepo com um `tsconfig.json` por pacote, `tsc --noEmit` na raiz só vê o que a config da raiz inclui.
- Medido nos evals: o hook não mudou a nota das skills Drizzle e Elysia, porque elas já mandavam rodar as checagens. O ganho é garantir a execução e a saída real no bloco de entrega.
- Hooks de frontmatter só rodam em pasta confiável.
