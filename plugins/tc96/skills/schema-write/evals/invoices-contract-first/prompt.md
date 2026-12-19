---
tags: [contract, zod]
max_turns: 50
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

We're building story S-1 of the billing epic (`docs/epics/billing/S-1/spec.md`). Before anyone writes the table, the API route or the admin screen, write the contract for the invoices capability: what the admin sends and gets back, and every error it can get. Prove it with tests. Do not create the table or the route.

Input files: apps/admin/package.json, apps/admin/src/features/invoices/index.ts, apps/api/package.json, apps/api/src/app.ts, docs/epics/billing/S-1/spec.md, package.json, packages/core/invoices/package.json, packages/core/invoices/src/index.ts, packages/core/shared/package.json, packages/core/shared/src/index.ts, packages/infra/database/package.json, packages/infra/database/src/index.ts, packages/infra/database/src/schemas/users.ts, tsconfig.json
