# chrome-devtools: origem e alterações

A skill `.claude/skills/chrome-devtools/` vem do catálogo do Tech Lead's Club.

- **Origem:** https://github.com/tech-leads-club/agent-skills, `packages/skills-catalog/skills/(tooling)/chrome-devtools/SKILL.md`
- **Commit:** `1da2195067c14ae5d44dc615b31cb26f50ebeb91` (2026-11-02)
- **Licença:** MIT, conforme o frontmatter da skill.
- **Servidor MCP:** [`chrome-devtools-mcp`](https://github.com/ChromeDevTools/chrome-devtools-mcp) (Apache-2.0), declarado no `.mcp.json` da raiz, na versão 1.11.0, com `--isolated` (perfil temporário a cada sessão) e `--no-usage-statistics`.
- **Alterações:**
  - a descrição foi reescrita para começar pelo "quando usar" e dizer o que fica com o `claude-in-chrome`;
  - foi acrescentada a seção "Setup in this pack" (o servidor, os nomes das ferramentas no Claude Code e quando usar cada navegador).
  - O resto do texto não mudou.
