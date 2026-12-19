---
id: DRZ-SCHEMA-07
title: Set the same casing in drizzle.config.ts and in drizzle()
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/sql-schema-declaration
  - https://orm.drizzle.team/docs/drizzle-config-file
---

# Set the same casing in drizzle.config.ts and in drizzle()

On 0.x, `casing: "snake_case"` maps camelCase keys (`firstName`) to
snake_case columns (`first_name`). It is read in two places that do not
know about each other: `drizzle-kit` uses the config's value to write the
migration, and the runtime client uses its own option to write queries.
Set in one place only, the migration creates `first_name` and every query
asks for `"firstName"`.

## Bad

```ts
// drizzle.config.ts
import { defineConfig } from "drizzle-kit";

export default defineConfig({
  dialect: "postgresql",
  schema: "./src/db/schema.ts",
  out: "./drizzle",
  casing: "snake_case",
});

// src/db/client.ts
import { drizzle } from "drizzle-orm/node-postgres";
import * as schema from "./schema";

export const db = drizzle(process.env.DATABASE_URL!, { schema });
```

Checked on 0.45.4 with PGlite: the first insert rejects with
`DrizzleQueryError`, cause `column "firstName" of relation "users" does not exist`.

## Good

```ts
// drizzle.config.ts
import { defineConfig } from "drizzle-kit";

export default defineConfig({
  dialect: "postgresql",
  schema: "./src/db/schema.ts",
  out: "./drizzle",
  casing: "snake_case",
});

// src/db/client.ts
import { drizzle } from "drizzle-orm/node-postgres";
import * as schema from "./schema";

export const db = drizzle(process.env.DATABASE_URL!, { schema, casing: "snake_case" });
```

## Notes

- Without `casing`, name each column: `firstName: text("first_name")`. Do not
  mix both styles in one project.
- Every other client the project builds (a test factory, a script, a worker)
  passes the same option. `pushSchema` from `drizzle-kit/api` ignores it:
  `testing.md § The test database`.
- Adding or changing `casing` on a database that already exists renames
  every column in the next migration: ask first (`project.md § 4`).
- On 1.x the option is gone; casing is set per table with `snakeCase.table`:
  `v1.md § Client`.
