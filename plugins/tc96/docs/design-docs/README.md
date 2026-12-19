---
description: Origem, versão e alterações do contrato de escrita e das skills doc-* trazidas do tc96-marketplace.
docs:
  - https://github.com/gblsmlo/tc96-marketplace
---

# Base de conhecimento

O contrato de escrita (`writing-contract.md`, regras `DD-*`) seguido pelas 9 skills `doc-*` deste projeto.

- **Origem:** o repositório gblsmlo/tc96-marketplace (em `docs:`), plugin compilado `dist/claude-code/plugins/tc96-design-docs/` (fonte em `skills/design-docs/`).
- **Commit:** `50e330eb13c862d23425b9008f79b30d082ac591` (2026-10-27), versão 0.16.0.
- **Licença:** a do repositório de origem (`LICENSE`).
- **Alterações em relação à origem:**
  - **Caminhos:** links relativos viraram caminhos a partir da raiz do projeto (`.claude/...`), e `tc96-design-docs:<skill>` virou o nome da skill.
  - **Agentes citados:** o tc96 citava agentes que não existem aqui. `repo-explorer` virou `frontend-explore`. As menções a `code-reviewer`, `spec-writer` e `workflow-plan` saíram. Os papéis em GAPs e donos (`product-manager`, `software-architect`) ficaram, como papéis do time.
  - **`doc-adr`:** a descrição diz o que fazer com uma decisão ainda em debate (não escrever o ADR e perguntar), em vez de só excluir o caso. Sem isso, a sessão principal às vezes escrevia o ADR sozinha.
  - O texto das regras e dos templates não mudou.
