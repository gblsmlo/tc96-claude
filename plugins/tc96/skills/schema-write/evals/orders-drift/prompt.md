---
tags: [contract, zod, drizzle-zod, elysia]
max_turns: 60
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

The admin app keeps sending orders the API rejects, and sometimes the API accepts a reference the database then refuses. The order shape is written three times: in `apps/api/src/features/orders/orders.routes.ts`, in `apps/admin/src/features/orders/lib/order-form-schema.ts` and as a hand-written type in `orders-api.ts`. Make one contract that both sides use, and add tests that fail the build the next time the contract, the `orders` table or the route drift apart.

Input files: apps/admin/package.json, apps/admin/src/features/orders/index.ts, apps/admin/src/features/orders/lib/order-form-schema.ts, apps/admin/src/features/orders/lib/orders-api.ts, apps/api/package.json, apps/api/src/app.ts, apps/api/src/features/orders/orders.routes.ts, package.json, packages/core/orders/package.json, packages/core/orders/src/index.ts, packages/core/shared/package.json, packages/core/shared/src/index.ts, packages/infra/database/package.json, packages/infra/database/src/index.ts, packages/infra/database/src/schemas/orders.ts, tsconfig.json
