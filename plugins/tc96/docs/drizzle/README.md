---
description: Índice das notas normativas de Drizzle e de onde vivem as regras DRZ-* que não estão nelas.
docs:
  - https://github.com/gblsmlo/tc96-marketplace
---

# Drizzle: base de conhecimento

As notas normativas que as skills `drizzle-*` deste projeto citam.

- `drizzle-orm.md`: entrada, modelo mental, roteamento e pontes com a stack.
- `drizzle-reads-and-relations.md`: `DRZ-QUERY-01`–`03` e `DRZ-RQB-*`.
- `drizzle-writes-and-transactions.md`: `DRZ-QUERY-04`–`07` e `DRZ-TX-*`.
- `drizzle-zod.md`: `DRZ-ZOD-*`.

Schema, migração, conexão, relações e versão (`DRZ-CORE-*`, `DRZ-SCHEMA-*`, `DRZ-MIG-*`, `DRZ-REL-*`) vivem na skill `drizzle` (`skills/drizzle/references/`).

- **Origem:** repositório `gblsmlo/tc96-marketplace` (link no front matter), plugin compilado `dist/claude-code/plugins/tc96-backend/` (fonte em `skills/drizzle/`).
- **Commit:** `50e330eb13c862d23425b9008f79b30d082ac591` (2026-10-27), versão 0.16.0.
- **Licença:** MIT, a do repositório de origem.
- **Alterações nas skills:**
  - links relativos e `${CLAUDE_PLUGIN_ROOT}/skills/` viraram caminhos a partir da raiz do projeto (`.claude/...`);
  - os evals da fonte (`skills/drizzle/<skill>/evals/`), que o plugin compilado não leva, foram copiados para `.claude/skills/<skill>/evals/` sem alteração.
  - O texto das notas, referências e scripts não mudou.
- **Skills citadas que não estão neste projeto:** `http-contract`, `http-diagnose`, `http-review`, `bun-test-build`, `bun-test-review` e `test-review` (família tc96-backend e tc96-core).
