---
id: DRZ-CORE-02
title: Export every table, enum and PostgreSQL schema from the schema module
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/sql-schema-declaration
  - https://orm.drizzle.team/docs/drizzle-kit-generate
---

# Export every table, enum and PostgreSQL schema from the schema module

`drizzle-kit` imports the files named by `schema` in its config and reads
their exports; a table, a `pgEnum` or a `pgSchema` that is declared but not
exported does not exist for it. A missing table means no `CREATE TABLE`; a
missing enum is worse, because the table that uses it is still created with
a column of type `"status"` that nothing creates, and the migration fails
when applied.

## Bad

```ts
import { integer, pgEnum, pgTable, text } from "drizzle-orm/pg-core";

const statusEnum = pgEnum("status", ["draft", "published"]);

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  status: statusEnum().notNull().default("draft"),
});

const auditLog = pgTable("audit_log", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  entry: text().notNull(),
});
```

`generate` writes `CREATE TABLE "posts"` with `"status" "status"` and no
`CREATE TYPE`, and nothing for `audit_log`.

## Good

```ts
import { integer, pgEnum, pgTable, text } from "drizzle-orm/pg-core";

export const statusEnum = pgEnum("status", ["draft", "published"]);

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  status: statusEnum().notNull().default("draft"),
});

export const auditLog = pgTable("audit_log", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  entry: text().notNull(),
});
```

## Notes

- Checked on drizzle-kit 0.31.11 through its API (`generateDrizzleJson` on
  the exports): the unexported enum gives no `CREATE TYPE`, the unexported
  `pgSchema("billing")` gives no `CREATE SCHEMA "billing"`.
- With the schema split in files, `schema/index.ts` re-exports each file;
  the runtime client needs that object too (`relations.md § Registering relations in the client`).
- `DRZ-SCHEMA-01` was an alias of this rule; cite `DRZ-CORE-02`.
