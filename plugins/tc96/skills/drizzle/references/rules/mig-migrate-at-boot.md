---
id: DRZ-MIG-03
title: Apply migrations at boot when no release step can run them
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/migrations
---

# Apply migrations at boot when no release step can run them

A serverless function or a single container often has no CI step with
database access between build and start. Then the app applies its own
migrations with the driver's `migrate()` before it serves, from the
`drizzle/` folder shipped with it. Relying on someone to run the CLI after
each deploy leaves new code running against an old schema.

## Bad

```ts
// src/server.ts: the deploy ships new code; the migration waits for someone to remember
import { drizzle } from "drizzle-orm/node-postgres";

export const db = drizzle(process.env.DATABASE_URL!);
Bun.serve({ fetch: () => new Response("ok") });
```

## Good

```ts
// src/server.ts
import { drizzle } from "drizzle-orm/node-postgres";
import { migrate } from "drizzle-orm/node-postgres/migrator";

export const db = drizzle(process.env.DATABASE_URL!);
await migrate(db, { migrationsFolder: "./drizzle" });
Bun.serve({ fetch: () => new Response("ok") });
```

## Notes

- `migrate()` skips migrations already recorded, so every boot can call it
  (checked on PGlite: a second run applies nothing).
- The build must copy `drizzle/` next to the app; the path is read at runtime.
- When many instances boot at once, each one calls `migrate()`; that
  concurrency was not reproduced here (PGlite has one connection). Where the
  platform has a release or pre-deploy step, run `drizzle-kit migrate` there
  once instead (`mig-generate-migrate.md`).
