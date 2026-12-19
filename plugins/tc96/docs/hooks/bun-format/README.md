---
description: "O hook bun-format: formata com bun fmt e aplica correções do bun lint no arquivo recém-escrito; quando roda e onde está ligado."
---

# bun-format

Script: [`.claude/hooks/bun-format.sh`](../../../hooks/bun-format.sh)

Formata com `bun fmt` e aplica as correções seguras do `bun lint` **só no arquivo que o Claude acabou de escrever**. O que o linter não consegue corrigir sozinho volta para o Claude ainda durante a tarefa. É a variante Bun do [`biome-format`](../biome-format/README.md).

## Quando roda

- **Evento:** `PostToolUse`, com o matcher `Edit|Write|MultiEdit`.
- **Onde está ligado** (frontmatter): nenhum agente ou skill do pacote. Para ligar em um, veja o `bun-verify`, que usa o mesmo comando de busca do script.

## O que faz

1. Lê o caminho do arquivo no JSON do evento (`tool_input.file_path`).
2. Ignora o arquivo quando:
   - está em `node_modules/`, `.git/`, `dist/`, `build/` ou `.output/`;
   - não é `.ts`, `.tsx`, `.mts`, `.cts`, `.js`, `.jsx`, `.mjs`, `.cjs`, `.json`, `.jsonc` ou `.css`.
3. Confere que o Bun instalado tem `bun fmt` nativo. Sem ele, não faz nada. O hook nunca baixa nem atualiza o Bun.
4. Procura a config, subindo a partir do arquivo:
   - **formatação:** `.oxfmtrc.json`, ou um `bunfig.toml` com a seção `[fmt]`;
   - **lint:** `.oxlintrc.json`, ou um `bunfig.toml` com a seção `[lint]`. Só para arquivos JavaScript e TypeScript.
   - **Sem nenhuma das duas:** não faz nada. Se o repositório não decidiu um estilo, formatar reescreveria o arquivo inteiro.
5. Roda `bun fmt --no-script <arquivo>` e depois `bun lint --no-script --fix <arquivo>`, cada um a partir da pasta da sua config. Formata de novo depois das correções.
6. **Linter que não sobe** (config ou plugin que não carrega, dependências não instaladas): é problema de setup, não do arquivo. Vai para o log e não chega ao Claude.
7. **Saída 0:** silêncio. **Restaram diagnósticos:** devolve ao Claude uma mensagem `decision: "block"` com até 60 linhas, pedindo para corrigir ou justificar.

O `--no-script` faz o hook rodar a ferramenta, e não o script `lint` ou `fmt` do repositório, que costuma cobrir o projeto inteiro.

## Repetição e concorrência

- O hash do conteúdo processado fica em `${TMPDIR:-/tmp}/claude-bun-format/`. O mesmo conteúdo não é processado duas vezes.
- Com `flock` disponível, só uma execução por arquivo acontece de cada vez, com espera de até 20 s.

## Requisitos

`bash`, `jq`, `sha256sum` e um Bun com `bun fmt` e `bun lint` nativos. O `flock` é opcional.

## Depuração e teste manual

```bash
printf '{"tool_input":{"file_path":"%s"}}' "$PWD/src/file.ts" | BUN_FORMAT_LOG=/tmp/bun-format.log bash .claude/hooks/bun-format.sh
```

O log recebe uma linha por execução: `ran: status=<n> <arquivo>` ou o motivo de ter pulado.
