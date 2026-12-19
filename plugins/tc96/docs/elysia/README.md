---
description: Provenance of the Elysia notes (origin, commit, license, changes) and the skills they serve.
docs:
  - https://github.com/gblsmlo/tc96-marketplace
---

# Elysia: base de conhecimento

As notas normativas que as skills `elysia-*` deste projeto citam.

- **Origem:** repositório `gblsmlo/tc96-marketplace`, plugin compilado `dist/claude-code/plugins/tc96-backend/` (fonte em `skills/elysia/`).
- **Commit:** `50e330eb13c862d23425b9008f79b30d082ac591` (2026-10-27), versão 0.16.0.
- **Licença:** MIT, a do repositório de origem.
- **Alterações nas skills:**
  - links relativos e `${CLAUDE_PLUGIN_ROOT}/skills/` viraram caminhos a partir da raiz do projeto (`.claude/...`);
  - os evals da fonte (`skills/elysia/<skill>/evals/`), que o plugin compilado não leva, foram copiados para `.claude/skills/<skill>/evals/` sem alteração.
  - O texto das notas, referências e scripts não mudou.
- **Skills citadas que não estão neste projeto:** `http-contract`, `http-diagnose`, `http-review`, `bun-test-build`, `bun-test-review` e `test-review` (família tc96-backend e tc96-core).
