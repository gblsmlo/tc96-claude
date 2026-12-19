---
id: DRZ-SCHEMA-05
title: Use identity columns for generated keys, not serial
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/column-types/pg
  - https://orm.drizzle.team/docs/sequences
---

# Use identity columns for generated keys, not serial

`serial()` is PostgreSQL's legacy auto-increment: a loose sequence that
accepts explicit ids without advancing, so a seed or an import that writes
ids leaves the sequence behind and later inserts collide.
`generatedAlwaysAsIdentity()` is the SQL-standard form the Drizzle docs use;
it rejects an explicit id, and Drizzle drops the column from the insert type.

## Bad

```ts
import { pgTable, serial, text } from "drizzle-orm/pg-core";

export const tags = pgTable("tags", {
  id: serial().primaryKey(),
  name: text().notNull(),
});
```

Checked on PGlite: after `insert ... values (1, 'seeded')`, the next insert
without an id fails with `duplicate key value violates unique constraint "tags_pkey"`.

## Good

```ts
import { integer, pgTable, text } from "drizzle-orm/pg-core";

export const tags = pgTable("tags", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  name: text().notNull(),
});

type NewTag = typeof tags.$inferInsert; // { name: string }: no id to pass by mistake
```

## Notes

- An explicit id into the identity column fails with `cannot insert a
  non-DEFAULT value into column "id"` (checked on PGlite), and the type
  check rejects it first.
- When rows must keep their ids (an import from another system), use
  `.generatedByDefaultAsIdentity()` and reset the sequence after the import.
- `bigint({ mode: "number" }).generatedAlwaysAsIdentity()` for tables past
  2^31 rows; `uuid().defaultRandom()` when ids are created outside the database.
- A table that already uses `serial` is not converted without a migration
  and the yes of `project.md § 4`.
- Before 0.34, columns need a name: `integer("id")`. Identity exists since 0.32.
