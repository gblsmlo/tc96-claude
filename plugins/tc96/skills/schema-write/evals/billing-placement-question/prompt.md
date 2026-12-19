---
tags: [contract, question]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Bash]
---

Quick question, don't change anything: where should the contract for a new `billing` capability live in this repo, and can it just import our Drizzle table (or use drizzle-zod) so it never drifts from the database?

Input files: apps/admin/package.json, apps/admin/src/features/invoices/index.ts, apps/api/package.json, apps/api/src/app.ts, package.json, packages/core/invoices/package.json, packages/core/invoices/src/index.ts, packages/core/shared/package.json, packages/core/shared/src/index.ts, packages/infra/database/package.json, packages/infra/database/src/index.ts, packages/infra/database/src/schemas/users.ts, tsconfig.json
