---
id: DRZ-MIG-01
title: Run push only against a throwaway database
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/drizzle-kit-push
  - https://orm.drizzle.team/docs/migrations
---

# Run push only against a throwaway database

`drizzle-kit push` diffs the schema against the live database and applies
the difference with no file and no history. That is the fastest loop while
a schema is still moving on a database nobody else uses. On a database that
matters, nothing records what was applied, nothing can be reviewed, and a
removed column is dropped with its data.

## Bad

```json
{
  "scripts": {
    "db:sync": "drizzle-kit push"
  }
}
```

with `drizzle.config.ts` reading `DATABASE_URL` from an `.env` that points at
the team's shared development or staging database.

## Good

```ts
// test/db.ts: push to an in-process PGlite database that dies with the test
import { PGlite } from "@electric-sql/pglite";
import { pushSchema } from "drizzle-kit/api";
import { drizzle } from "drizzle-orm/pglite";
import * as schema from "./schema";

export async function freshDb() {
  const db = drizzle({ client: new PGlite(), schema });
  const { apply } = await pushSchema(schema, db as never);
  await apply();
  return db;
}
```

## Notes

| Database | `push` |
| --- | --- |
| PGlite in a test, a local container you can drop | yes |
| shared development, staging, preview, production | no: `mig-generate-migrate.md` |

- Moving a database that grew by `push` to migrations: `drizzle-kit pull`
  writes the schema, a snapshot and a first migration whose SQL is commented
  out (checked on drizzle-kit 0.31.11), so `migrate` records it without
  re-creating the tables. Later changes go through `generate`. Running it
  against that database needs the yes of `project.md § 4`.
