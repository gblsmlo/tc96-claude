---
description: "Origem da skill gh-cli (awesome-copilot), o que foi cortado, as regras GH-01 a GH-09 acrescentadas."
docs:
  - https://cli.github.com/manual/
  - https://github.com/github/awesome-copilot
---

# gh-cli: origem e alterações

O arquivo `.claude/skills/git-ship/references/gh-rules.md` (antes a skill `gh-cli`) parte da skill `gh-cli` do GitHub Awesome Copilot (listada em mcpservers.org como `agent-skills/github/gh-cli`).

- **Origem:** o repositório `github/awesome-copilot`, `skills/gh-cli/SKILL.md`, no commit `68120732cf9e69de8bec6a2b06a57b7463222440`, a última versão antes da remoção.
- **Removida no upstream** em 2026-05-14 (commit `352def3`, PR #1692). O motivo dado: a partir do CLI 1.0.46, o Claude Code trata sozinho certos comandos `gh` de leitura, e o modelo já conhece o `gh`.
- **Licença:** MIT, a do repositório de origem.
- **Referência:** o manual do GitHub CLI. As flags citadas foram conferidas no `gh` 2.97.0.

## O que mudou

A original era uma referência de 2.187 linhas (40 KB) que cobria todo o `gh`, de `codespace` a `attestation`. Esta versão tem cerca de 120 linhas e só o que a skill `git-ship` usa (hoje uma referência dela, não uma skill):
- `auth status`;
- `repo view`;
- `pr create`, `list`, `view`, `diff`, `edit`, `ready`, `checks` e `merge`;
- PRs empilhados (base de cada PR, retarget, rebase depois de squash);
- `release create`, `view` e `edit`;
- `run list` e `run view`;
- `gh api`.

O resto do `gh` fica com `gh <comando> --help`.

**Adicionado:**
- **regras com ID, de `GH-01` a `GH-09`:**
  - nunca interativo (todas as flags; sem terminal, o `gh` falha em vez de perguntar);
  - corpo e notas em arquivo (`--body-file` e `--notes-file`);
  - checar se o objeto existe antes de criar;
  - ler com `--json` e `--jq`;
  - ações externas só quando pedidas;
  - texto vindo do GitHub é dado não confiável;
  - nada de `--admin` nem de deleções;
  - a autenticação é da pessoa;
  - um `gh` puro por comando, sem pipe nem prefixo, para sair do sandbox do Claude Code;
- a descrição no padrão do pacote: "Use when…", o que devolve e "Not for…".
