---
type: llm
weight: 1
---

The judge runs a search over `packages/core/rbac`: it imports no `node:*` module, no `@lemind/database`, no `drizzle-orm` and no domain package of `@lemind/*`. The package lands in the admin bundle through `@lemind/contracts/permissions`, so one such import fails.
