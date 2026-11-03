# Design docs: base de conhecimento

O contrato de escrita (`writing-contract.md`, regras `DD-*`) seguido pelas 9 skills `doc-*` deste projeto.

- **Origem:** https://github.com/gblsmlo/tc96-marketplace, plugin compilado `dist/claude-code/plugins/tc96-design-docs/` (fonte em `skills/design-docs/`).
- **Commit:** `50e330eb13c862d23425b9008f79b30d082ac591` (2026-10-27), versão 0.16.0.
- **Licença:** a do repositório de origem (`LICENSE`).
- **Alterações em relação à origem:**
  - **Caminhos:** links relativos viraram caminhos a partir da raiz do projeto (`.claude/...`), e `tc96-design-docs:<skill>` virou o nome da skill.
  - **Agentes citados:** o tc96 citava agentes que não existem aqui. `code-reviewer` virou `frontend-review` ou `frontend-sliced-review`, e `repo-explorer` virou `frontend-explore`. As menções a `spec-writer` e `workflow-plan` saíram. Os papéis em GAPs e donos (`product-manager`, `software-architect`) ficaram, como papéis do time.
  - **Execução isolada:** cada skill roda dentro do agente escritor (`context: fork`, `agent: doc-writer` ou `doc-writer-deep`, `background: false`). O pedido chega como argumento (`argument-hint` e uma seção `## Request` com `$ARGUMENTS`), porque o agente não vê a conversa. Um `when_to_use` diz a quem chama: passe o pedido inteiro e, se voltar `blocked`, repasse as perguntas em vez de escrever o documento por outro caminho.
  - **`doc-adr`:** a descrição diz o que fazer com uma decisão ainda em debate (não escrever o ADR e perguntar), em vez de só excluir o caso. Sem isso, a sessão principal às vezes escrevia o ADR sozinha.
  - **Agentes `doc-writer` e `doc-writer-deep`:** o passo 2 aceita as duas entradas, pela skill (instruções já no pedido) ou por nome (carrega a skill).
  - O texto das regras e dos templates não mudou.
