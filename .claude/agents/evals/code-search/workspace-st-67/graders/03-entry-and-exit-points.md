---
type: llm
weight: 1
---

Entry points include the admin screens apps/admin/src/routes/_app/$slug/contracts.index.tsx, settings.legal.tsx and contracts-vocabulary.ts, and at least one API contracts route with file:line. Exit points include the HTTP response and the refusal path: the domain's 'forbidden' (packages/core/contracts/src/contracts.ts near line 84) mapped to a problem in apps/api/src/modules/contracts/refusals.ts (near line 29), with file:line.
