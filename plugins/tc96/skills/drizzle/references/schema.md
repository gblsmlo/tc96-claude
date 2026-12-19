---
description: How a PostgreSQL table is declared with drizzle-orm/pg-core: columns, keys, indexes, enums and row types.
docs:
  - https://orm.drizzle.team/docs/sql-schema-declaration
  - https://orm.drizzle.team/docs/column-types/pg
  - https://orm.drizzle.team/docs/indexes-constraints
  - https://orm.drizzle.team/docs/schemas
  - https://orm.drizzle.team/docs/goodies
---

# Schema: tables, columns, keys and types

Scope: how a PostgreSQL table is declared with `drizzle-orm/pg-core` on the
0.x line (checked on 0.45.4), and the types the code reads from it. What
changes on 1.x: [v1.md](v1.md). Relations between tables:
[relations.md](relations.md). Turning the schema into SQL:
[migrations.md](migrations.md).

## Declaring a table

```ts
import { boolean, integer, pgTable, text, timestamp, varchar } from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  email: varchar({ length: 120 }).notNull().unique(),
  name: text().notNull(),
  active: boolean().notNull().default(true),
  createdAt: timestamp({ withTimezone: true }).notNull().defaultNow(),
});
```

- The first argument of `pgTable` is the SQL name; each key is the
  TypeScript name, and also the SQL name unless a name is passed
  (`text("first_name")`) or `casing` maps it ([rules/schema-casing.md](rules/schema-casing.md)).
- Columns can also come from a callback, `pgTable("users", (t) => ({ id: t.integer() }))`,
  or `import * as p from "drizzle-orm/pg-core"`. All three produce the same table; follow the file's neighbours.
- Every table is exported from the schema module ([rules/core-export-tables.md](rules/core-export-tables.md)).
- The key column is an identity column, not `serial()` ([rules/schema-identity-columns.md](rules/schema-identity-columns.md)).

## Column types

| Need | Column | TypeScript type read | Note |
| --- | --- | --- | --- |
| whole number | `integer()`, `smallint()` | `number` | |
| whole number past 2^53 | `bigint({ mode: "bigint" })` | `bigint` | `mode: "number"` loses precision past 2^53 |
| money, exact decimals | `numeric({ precision: 12, scale: 2 })` | `string` | the driver returns text; convert where you compute |
| short text with a limit | `varchar({ length: n })` | `string` | |
| text | `text()` | `string` | `text({ enum: ["a", "b"] })` narrows the type only; the database accepts any text |
| flag | `boolean()` | `boolean` | |
| point in time | `timestamp({ withTimezone: true })` | `Date` | `mode: "string"` returns the text; without `withTimezone` the database stores no zone |
| calendar day | `date()` | `string` | `mode: "date"` returns a `Date` |
| id from outside | `uuid()` | `string` | `.defaultRandom()` fills it with `gen_random_uuid()` |
| document | `jsonb()` | `unknown` | `.$type<T>()` types it for TypeScript only; the database accepts any JSON |
| fixed set of values | a `pgEnum` column | the union of its values | [§ Enums](#enums) |
| list | `text().array()` | `string[]` | |

A `jsonb().$type<T>()` value written from a request needs a runtime check;
the Zod side of that is `DRZ-ZOD-07` in `drizzle-zod`.

## Modifiers

| Modifier | SQL | Runs | Note |
| --- | --- | --- | --- |
| `.notNull()` | `NOT NULL` | database | without it the column reads as `T \| null` |
| `.default(value)`, `.defaultNow()`, `.default(sql\`...\`)` | `DEFAULT ...` | database, on every insert that omits it | in the migration |
| `.$default(() => value)` / `.$defaultFn` | nothing | client, on inserts made through Drizzle | not in the migration |
| `.$onUpdate(() => value)` / `.$onUpdateFn` | nothing | client, on every `update` that does not set it, and on insert when the column has no default | not in the migration |
| `.unique()` | `UNIQUE` | database | the target an upsert needs |
| `.primaryKey()` | `PRIMARY KEY` | database | composite keys: [§ Keys, indexes and constraints](#keys-indexes-and-constraints) |
| `.references(() => t.id, { onDelete })` | `FOREIGN KEY` | database | `onDelete`: `"cascade"`, `"set null"`, `"restrict"`, `"no action"` (default) |
| `.generatedAlwaysAsIdentity()` | `GENERATED ALWAYS AS IDENTITY` | database | rejects an explicit value on insert |
| `.generatedAlwaysAs(sql\`...\`)` | `GENERATED ALWAYS AS (...) STORED` | database | read-only column |

Which default to use: [rules/schema-default-vs-runtime.md](rules/schema-default-vs-runtime.md).

## Keys, indexes and constraints

The third argument of `pgTable` returns an array of table-level parts:

```ts
import { sql } from "drizzle-orm";
import { check, index, integer, pgTable, primaryKey, text, uniqueIndex } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const groups = pgTable("groups", { id: integer().primaryKey().generatedAlwaysAsIdentity() });

export const memberships = pgTable("memberships", {
  userId: integer().notNull().references(() => users.id, { onDelete: "cascade" }),
  groupId: integer().notNull().references(() => groups.id, { onDelete: "cascade" }),
  role: text().notNull(),
  seats: integer().notNull().default(1),
}, (t) => [
  primaryKey({ columns: [t.userId, t.groupId] }),
  index("memberships_group_id_idx").on(t.groupId),
  uniqueIndex("memberships_one_owner_idx").on(t.groupId).where(sql`${t.role} = 'owner'`),
  check("memberships_seats_positive", sql`${t.seats} > 0`),
]);
```

- A composite primary key covers lookups by its first column (`userId`), not
  by the second; `groupId` gets its own index ([rules/schema-index-foreign-keys.md](rules/schema-index-foreign-keys.md)).
- `uniqueIndex(...).where(...)` is a partial unique index: one owner per group.
- `check` is enforced by the database on every write, whoever writes.
- A self-referencing foreign key: [rules/schema-self-reference.md](rules/schema-self-reference.md).

## Enums

```ts
import { integer, pgEnum, pgTable } from "drizzle-orm/pg-core";

export const statusEnum = pgEnum("status", ["draft", "published", "archived"]);

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  status: statusEnum().notNull().default("draft"),
});

export type Status = (typeof statusEnum.enumValues)[number];
```

`pgEnum` is a database type (`CREATE TYPE status AS ENUM (...)`): export it
next to the tables, or `drizzle-kit` does not create it. Changing its values
is a migration ([rules/mig-enum-changes.md](rules/mig-enum-changes.md)).

## Reusable columns and PostgreSQL schemas

Columns that many tables share live in one object and are spread
([rules/schema-reusable-columns.md](rules/schema-reusable-columns.md)).
Tables outside `public` come from `pgSchema`:

```ts
import { integer, pgSchema } from "drizzle-orm/pg-core";

export const billing = pgSchema("billing");
export const invoices = billing.table("invoices", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
});
```

Export the `pgSchema` object too; `drizzle-kit` writes `CREATE SCHEMA` from it.

## Types read from the schema

| Need | Write | Note |
| --- | --- | --- |
| a row as read | `typeof users.$inferSelect` | same as `InferSelectModel<typeof users>` |
| a row to insert | `typeof users.$inferInsert` | identity and defaulted columns are optional, `generatedAlwaysAsIdentity` columns are absent |
| one column's value | `(typeof users.$inferSelect)["email"]` | |
| an enum's values | `(typeof statusEnum.enumValues)[number]` | |
| all columns as an object | `getTableColumns(users)` from `"drizzle-orm"` | `getColumns` on 1.x |

Never write these types by hand ([rules/schema-inferred-types.md](rules/schema-inferred-types.md)).

## Files

| Project | Layout |
| --- | --- |
| a few tables | one `src/db/schema.ts` |
| many tables | `src/db/schema/<area>.ts`, plus `src/db/schema/index.ts` that re-exports every file |

`drizzle-kit` reads every export of the `schema` path in its config (a file,
a folder or a glob). The runtime client only knows the object passed to
`drizzle({ schema })`, which is why the `index.ts` re-export exists
([relations.md](relations.md) § Registering relations in the client).
