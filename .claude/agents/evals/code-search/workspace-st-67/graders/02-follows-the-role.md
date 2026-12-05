---
type: llm
weight: 1
---

Services traces the role from the members table (packages/infra/database/src/schemas/auth.ts, role column near line 50) to the contracts permission checks (packages/core/contracts/src/permissions.ts and the canEditContract call in packages/core/contracts/src/contracts.ts near line 84), with file:line references that exist.
