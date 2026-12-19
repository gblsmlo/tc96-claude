---
id: DRZ-MIG-05
title: Change a pgEnum's values through a migration that moves the rows first
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/column-types/pg
  - https://orm.drizzle.team/docs/kit-custom-migrations
---

# Change a pgEnum's values through a migration that moves the rows first

A `pgEnum` is a PostgreSQL type, not a TypeScript union. Adding a value is
a safe `ALTER TYPE ... ADD VALUE`. Removing or renaming one makes
`drizzle-kit` recreate the type: the column is cast to `text`, the type is
dropped and created again, and the column is cast back. Any row that still
holds the removed value makes that last cast fail, half-way through the
migration.

## Bad

```ts
import { integer, pgEnum, pgTable } from "drizzle-orm/pg-core";

// was ["draft", "published", "archived"]; "published" removed in the schema only
export const statusEnum = pgEnum("status", ["draft", "archived"]);

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  status: statusEnum().notNull().default("draft"),
});
```

Checked on drizzle-kit 0.31.11 and PGlite: the generated migration fails
with `invalid input value for enum status: "published"` on a table that has
such a row.

## Good

Move the rows in a migration of their own, then change the enum:

```bash
bunx drizzle-kit generate --custom --name move_published_to_archived
```

```sql
-- drizzle/0007_move_published_to_archived.sql
UPDATE "posts" SET "status" = 'archived' WHERE "status" = 'published';
```

```ts
import { integer, pgEnum, pgTable } from "drizzle-orm/pg-core";

export const statusEnum = pgEnum("status", ["draft", "archived"]);

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  status: statusEnum().notNull().default("draft"),
});
```

Then `bunx drizzle-kit generate --name drop_published_status`, read the SQL
(`mig-review-generated-sql.md`), and apply both in order.

## Notes

| Change | Generated SQL | Safe |
| --- | --- | --- |
| add a value | `ALTER TYPE "public"."status" ADD VALUE 'x'` | yes |
| remove or rename a value | cast to `text`, `DROP TYPE`, `CREATE TYPE`, cast back | only after no row holds it |

- Removing a value loses information: it needs the yes of `project.md § 4`.
- A set of values that changes often fits a lookup table with a foreign key
  better than an enum.
