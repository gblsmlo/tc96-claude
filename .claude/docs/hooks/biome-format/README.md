# biome-format

Script: [`.claude/hooks/biome-format.sh`](../../../hooks/biome-format.sh)

Formata com o Biome e aplica as correções seguras de lint **só no arquivo que o Claude acabou de escrever**. O que o Biome não consegue corrigir sozinho volta para o Claude ainda durante a tarefa.

## Quando roda

- **Evento:** `PostToolUse`, com o matcher `Edit|Write|MultiEdit`. Ou seja, logo depois de cada edição de arquivo.
- **Onde está ligado** (frontmatter):
  - agentes: `frontend-builder`, `frontend-ui-builder` (o `backend-builder` usa o [`bun-format`](../bun-format/README.md));
  - skills: `react-developer`, `react-form`, `react-hook`, `tanstack-router`, `tanstack-query`, `tailwind-build`, `storybook-write`.
- O comando procura o script, nesta ordem, em `$CLAUDE_PROJECT_DIR/.claude/hooks` (pacote no projeto), `~/.claude/hooks` (pacote na máquina) e `$CLAUDE_PLUGIN_ROOT/hooks` (plugin `tc96`, cuja raiz é a pasta `.claude/`). Se não achar em nenhum, sai com 0.
- O hook de uma skill continua ativo até o fim da sessão depois que ela é carregada. Por isso toda saída "não fazer nada" é barata.

## O que faz

1. Lê o caminho do arquivo no JSON do evento (`tool_input.file_path`).
2. Ignora o arquivo quando:
   - está em `node_modules/`, `.git/`, `dist/`, `build/` ou `.output/`;
   - não é um tipo que o Biome trata (`.ts`, `.tsx`, `.mts`, `.cts`, `.js`, `.jsx`, `.mjs`, `.cjs`, `.json`, `.jsonc`, `.css`, `.graphql`, `.gql`).
3. Procura, subindo a partir do arquivo, um `biome.json` ou `biome.jsonc` e o binário local `node_modules/.bin/biome`.
   - **Sem config:** não faz nada. Se o repositório não decidiu um estilo, formatar reescreveria o arquivo inteiro.
   - **Sem binário local:** não faz nada. O hook nunca baixa o Biome.
   - A busca sobe a partir do arquivo, então worktrees e pacotes de monorepo usam a config e o binário deles.
4. Roda `biome check --write` no arquivo, a partir da pasta da config.
5. **Saída 0:** silêncio. **Restaram diagnósticos:** devolve ao Claude uma mensagem `decision: "block"` com até 60 linhas de diagnóstico, pedindo para corrigir ou justificar.

## Repetição e concorrência

- O hash do conteúdo processado fica em `${TMPDIR:-/tmp}/claude-biome-hook/`. Se o mesmo conteúdo chegar de novo, é ignorado. Por isso pode ser registrado mais de uma vez (agente e skill ao mesmo tempo) sem rodar duas vezes.
- Com `flock` disponível, só uma execução por arquivo acontece de cada vez, com espera de até 20 s.

## Requisitos

`bash`, `jq` e `sha256sum`. O `flock` é opcional. No projeto: `@biomejs/biome` instalado e um `biome.json`.

## Depuração e teste manual

```bash
BIOME_HOOK_LOG=/tmp/biome-hook.log claude          # uma linha por execução: skip/ran e o motivo
echo '{"tool_input":{"file_path":"'"$PWD"'/src/x.tsx"}}' | .claude/hooks/biome-format.sh
```

Se não sair nada, o arquivo estava limpo, ou foi ignorado (o log diz qual dos dois). Se sair JSON com `"decision": "block"`, sobraram diagnósticos.

## Ligar em outro agente ou skill

```yaml
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "$HOME/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/../../hooks"; do [ -x "$d/biome-format.sh" ] && exec "$d/biome-format.sh"; done; exit 0'''
```

## Limitações

- Só existe a variante Biome. Um projeto com outro formatador (Prettier, ESLint, Vite+) precisa de um script irmão próprio.
- Formata o arquivo editado, nunca o projeto inteiro. Um diagnóstico que dependa de outro arquivo só aparece quando esse outro arquivo for editado.
- Hooks de frontmatter só rodam em pasta confiável (trust aceito no Claude Code).
