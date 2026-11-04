# tlc-spec-driven: origem e alterações

A skill `.claude/skills/tlc-spec-driven/` é a **Tech Lead's Club - Spec-Driven Development** (v4.1.0), de Felipe Rodrigues (github.com/felipfr).

- **Origem:** https://github.com/tech-leads-club/agent-skills, pasta `packages/skills-catalog/skills/(development)/tlc-spec-driven/`
- **Commit:** `1da2195067c14ae5d44dc615b31cb26f50ebeb91` (2026-11-02)
- **Licença:** CC-BY-4.0, conforme o frontmatter da skill (o repositório de origem é MIT). A CC-BY-4.0 pede atribuição e a indicação das mudanças, feitas aqui.
- **Alterações:**
  - a descrição foi reescrita para começar pelo "quando usar" e dizer o que fica com `doc-prd` e `doc-spec`;
  - o `SKILL.md` ganhou uma linha, no início de "Sub-Agent Delegation", apontando para `references/tc96-integration.md`;
  - `references/tc96-integration.md` é novo e é deste projeto: qual agente executa cada lote, o merge do worktree depois de cada lote, o verificador (`sdd-verifier`) e a divisão de `.specs/` com as skills `doc-*`.
  - O resto das regras, referências e scripts não mudou.
