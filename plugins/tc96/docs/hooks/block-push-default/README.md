---
description: "O hook block-push-default: nega o git push que chega à main ou à master enquanto o git-ship roda; quando roda, o que nega e o que deixa passar."
docs:
  - https://code.claude.com/docs/en/hooks.md
---

# block-push-default

Script: [`skills/git-ship/scripts/block-push-default.py`](../../../skills/git-ship/scripts/block-push-default.py), interno da skill `git-ship`

Antes de cada `git push` feito pela skill `git-ship`, o hook confere para onde o push vai. Se o destino for `main` ou `master`, nega o comando e devolve o motivo ao Claude.

**Por que existe:** o `git-ship` libera `Bash(git:*)` no `allowed-tools`, então as permissões da skill já não barram um push para a branch padrão. O `.claude/settings.json` deste repositório nega esses pushes, mas um projeto que só instala o plugin não tem essas regras. O hook leva o bloqueio junto com a skill.

## Quando roda

- **Evento:** `PreToolUse`, com matcher `Bash` e `if: "Bash(git *push*)"`. O padrão cobre também `git -C <pasta> push`.
- **`timeout`:** 15 s.
- **`onFailure: block`:** se o próprio hook falha (erro ou timeout), o push é barrado.
- **Onde está ligado:** no `hooks.json` do plugin, para todo push da sessão, e no frontmatter do `git-ship`.
- O comando procura o script em `${CLAUDE_SKILL_DIR}/scripts`, `$CLAUDE_PROJECT_DIR/.claude/skills/git-ship/scripts` e `$CLAUDE_PLUGIN_ROOT/skills/git-ship/scripts`. Se não achar em nenhum, sai com 2 e o push é barrado.

## O que faz

Separa o comando em `&&`, `||`, `;`, `|` e quebra de linha e confere cada `git push`. Nega quando:

- um refspec tem `main` ou `master` como destino: `main`, `+master`, `HEAD:main`, `feat/x:refs/heads/master`;
- não há refspec, ou o refspec é `HEAD`, e a branch atual é `main` ou `master`;
- o push usa `--all` ou `--mirror`, que enviam todas as branches.

A branch atual vem de `git rev-parse --abbrev-ref HEAD` na pasta da sessão, ou na pasta de `git -C <pasta>` quando o comando a indica. Uma pasta relativa conta a partir da pasta da sessão.

## Respostas

- **Liberado:** sai com 0, sem saída.
- **Negado:** `permissionDecision: "deny"` com o motivo, por exemplo:

```
git-ship never pushes to main or master: `HEAD` pushes to `main`. Push the feature branch with `git push -u origin <branch>` and open a PR.
```

## Requisitos

- `python3` e `git` no PATH.

## Teste manual

Num repositório na `main`:

```bash
printf '%s' '{"cwd":"'"$PWD"'","tool_input":{"command":"git push origin HEAD"}}' | python3 -I plugins/tc96/skills/git-ship/scripts/block-push-default.py
```

Sai um JSON com `"permissionDecision": "deny"`. Trocando o comando por `git push -u origin feat/x`, não sai nada.

Testado em 2026-12-18, chamando o script direto: 17 comandos com a sessão na `main` e numa branch de feature, e 8 com `git -C` para um repositório na `main`. Todos com o resultado esperado. Ainda não foi visto disparando numa sessão real do Claude Code.

## Limitações

- **Push forçado para outra branch passa.** `--force`, `-f` e `+refspec` ficam com as regras `deny` do `settings.json`.
- **Só lê o comando que o Claude digitou.** Um `git push` dentro de um script (`bash release.sh`) ou um alias do git passa.
- **Só conhece `main` e `master`.** Um repositório cuja branch padrão tem outro nome não fica protegido.
- **Não aceita variável `*_LOG`** de depuração, ao contrário dos outros hooks do pacote.
- **Só roda em pasta confiável**, como todo hook de frontmatter.
