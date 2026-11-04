# conventional-commit: origem e alterações

A skill `.claude/skills/conventional-commit/` parte da skill `conventional-commit` do GitHub Awesome Copilot.

- **Origem:** https://github.com/github/awesome-copilot, `skills/conventional-commit/SKILL.md` (listada em mcpservers.org como `agent-skills/github/conventional-commit`)
- **Commit:** `caab1f623bb68a330f294a11279597d7ae7be737` (2026-02-24)
- **Licença:** MIT, a do repositório de origem.
- **Especificação:** [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)

## O que mudou

O texto original foi reescrito quase todo. Ficaram dele o fluxo (`git status`, `git diff`, staging, mensagem, commit), a lista de tipos e a estrutura tipo, escopo, descrição, corpo e rodapé.

- **A descrição** começa pelo "quando usar", diz o que a skill devolve e o que fica com a `doc-pr` e com a `tlc-spec-driven`.
- **O commit só acontece quando a pessoa pede.** O original mandava o Copilot rodar `git commit` "sem confirmação". A skill nunca faz push, nunca usa `--no-verify` e nunca faz `--amend` de um commit publicado.
- **`git commit -F <arquivo>` em vez de `-m`.** O `-m` com uma linha só perde o corpo e os rodapés. Além disso, uma mensagem que cite uma flag proibida no `settings.json` (como as de regravar snapshots) seria negada, porque a regra de deny compara a linha de comando inteira.
- **Correção de um exemplo.** O original tinha `feat!: send email on registration (BREAKING CHANGE: email service required)`. Pela especificação (itens 12, 13 e 16), a explicação vai num rodapé `BREAKING CHANGE:`, não no título.
- **Regras com ID** (`CC-01` a `CC-10`), ligadas aos itens da especificação. A `CC-10` diz que a convenção do repositório (commitlint, CONTRIBUTING, o log) vence.
- **Novidades:**
  - a tabela de qual tipo usar;
  - o que conta como breaking change neste layout de monorepo (`type App`);
  - a divisão de um diff misturado em vários commits;
  - o staging por nome, nunca de `.env*`;
  - o bloco de entrega.
- **O validador `scripts/check_message.py` é novo.** Ele checa o formato do título, o tipo (ou a lista do repositório com `--types`), o modo, a caixa e o ponto final da descrição, o tamanho do título, as linhas em branco, os tokens de rodapé, a caixa de `BREAKING CHANGE` e um `!` sem rodapé que explique a quebra. Sai com 1 em qualquer `ERROR`.
  - Testado em 17 mensagens certas e erradas.
  - Também nos 29 commits deste repositório: 24 OK e 5 com aviso de título acima de 72 caracteres.
- **O script `scripts/release_notes.py` é novo e é usado pelo agente `git-ship`.** Ele calcula a próxima versão SemVer a partir dos commits desde a última tag `v*`: breaking sobe a major (a minor na série 0.x), `feat` sobe a minor, `fix`, `perf` e `revert` sobem a patch. Também escreve a seção do `CHANGELOG.md` no formato Keep a Changelog, com link de comparação, ou só as notas para o `gh release`. Testado em repositórios de teste com tags, sem tags e na série 0.x.
- **Formato XML.** O original embrulhava as instruções em XML, um formato pensado para o Copilot. Isso foi trocado por tabelas e listas, no padrão das outras skills do pacote.

## Relação com a tlc-spec-driven

No fluxo `tlc-spec-driven`, cada tarefa vira um commit validado pelo `check_commit.py` daquela skill, que tem lista de tipos própria (sem `revert`) e verifica as provas da feature. Nesse fluxo, quem decide é o `check_commit.py`. Esta skill é para os commits fora dele.
