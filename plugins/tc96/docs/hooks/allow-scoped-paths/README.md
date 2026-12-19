# allow-scoped-paths

Aprova sem perguntar `rm`, `mv` e `git worktree remove` quando todo caminho do comando fica dentro de uma pasta livre:

- `<projeto>/.claude/worktrees/`;
- o rascunho das sessões, `/tmp/claude-<uid>` (no macOS, `/private/tmp/claude-<uid>`);
- as pastas de `TC96_FREE_PATHS`, separadas por `:`.

Fica em silêncio, e o fluxo normal de permissão decide, quando:

- o comando tem `;`, `&`, `|`, `$(`, crase, redirecionamento, curinga (`*`, `?`, `[`, `{`) ou `~`;
- `rm` traz opção além de `-r`, `-R` e `-f`, ou `mv` e `git worktree remove` trazem qualquer opção (`--force` incluído);
- algum caminho, depois de resolver `..` e links simbólicos, cai fora das pastas livres ou é a própria pasta livre.

## Ligar

A regra `ask` e a regra `deny` continuam valendo depois de um `allow` do hook. Para o hook ter efeito, tire `Bash(rm *)`, `Bash(mv *)` e `Bash(git worktree remove*)` de `permissions.ask`: sem regra, o que o hook não aprova volta a pedir confirmação.

```json
"hooks": {
  "PreToolUse": [
    {
      "matcher": "Bash",
      "hooks": [
        { "type": "command", "command": "python3 -I \"$HOME/.claude/hooks/allow-scoped-paths.py\"", "timeout": 10 }
      ]
    }
  ]
}
```
