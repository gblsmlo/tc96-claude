---
title: Drizzle schema
kind: guide
description: "The rules for declaring Drizzle tables: identity keys, defaults, shared columns, inferred types, casing, indexes and self references."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: DRZ-SCHEMA
aliases: []
---

# Drizzle schema

Rules `DRZ-SCHEMA-*`. The index of every `DRZ-*` family is [README.md](README.md).

## Contents

1. DRZ-SCHEMA-02 Annotate a self-referencing foreign key with AnyPgColumn
2. DRZ-SCHEMA-03 Declare shared columns once and spread them
3. DRZ-SCHEMA-04 Pick .default() for database values and $defaultFn() for app values
4. DRZ-SCHEMA-05 Use identity columns for generated keys, not serial
5. DRZ-SCHEMA-06 Read row types from the table, never write them by hand
6. DRZ-SCHEMA-07 Set the same casing in drizzle.config.ts and in drizzle()
7. DRZ-SCHEMA-08 Index the foreign key columns that queries filter or join on

- `DRZ-SCHEMA-01` Removed in 1.0.0: it was an alias of `DRZ-CORE-02`; cite `DRZ-CORE-02`.

## DRZ-SCHEMA-02 Annotate a self-referencing foreign key with AnyPgColumn

- **`DRZ-SCHEMA-02`** Annotate the callback of a self-referencing foreign key with `AnyPgColumn`.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/indexes-constraints

A table whose column references the same table (a parent comment, an
inviter, a manager) uses itself inside its own declaration. TypeScript has
not finished inferring the table at that point, so the callback's return
type has to be written down.

### Bad

It fails the type check by design:

<!-- nocheck -->
```ts
import { integer, pgTable } from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  invitedBy: integer().references(() => users.id),
});
```

Under `strict`, `tsc` stops with "'users' implicitly has type 'any' because
it does not have a type annotation and is referenced directly or indirectly
in its own initializer".

### Good

```ts
import { integer, pgTable, type AnyPgColumn } from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  invitedBy: integer().references((): AnyPgColumn => users.id, { onDelete: "set null" }),
});
```

### Notes

- Only the self reference needs it; a reference to another table does not.
- The alternative is a table-level `foreignKey({ columns: [t.invitedBy], foreignColumns: [t.id] })`
  in the third argument of `pgTable`, which needs no annotation.
- The relation for `with` is a separate declaration: [Drizzle relations](drizzle-relations.md).

## DRZ-SCHEMA-03 Declare shared columns once and spread them

- **`DRZ-SCHEMA-03`** Declare columns that several tables share once, as one object of column builders, and spread it into each table.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/sql-schema-declaration

Columns that every table carries (timestamps, soft delete, a tenant id)
drift when each table declares them: one gets `withTimezone`, another
forgets `notNull`, a third has no `$onUpdate`. One object of column
builders, spread into each table, keeps them identical.

### Bad

```ts
import { integer, pgTable, text, timestamp } from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  name: text().notNull(),
  createdAt: timestamp({ withTimezone: true }).notNull().defaultNow(),
  updatedAt: timestamp({ withTimezone: true }).$onUpdate(() => new Date()),
});

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  title: text().notNull(),
  createdAt: timestamp().defaultNow(),
  updatedAt: timestamp(),
});
```

`posts.createdAt` has no zone and accepts `null`; `posts.updatedAt` is never set.

### Good

```ts
import { integer, pgTable, text, timestamp } from "drizzle-orm/pg-core";

export const timestamps = {
  createdAt: timestamp({ withTimezone: true }).notNull().defaultNow(),
  updatedAt: timestamp({ withTimezone: true }).$onUpdate(() => new Date()),
};

export const users = pgTable("users", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  name: text().notNull(),
  ...timestamps,
});

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  title: text().notNull(),
  ...timestamps,
});
```

### Notes

- Spreading the same builders into two tables is safe: each table builds
  its own column objects (checked on 0.45.4: `users.createdAt !== posts.createdAt`,
  and inserts into both fill their own values).
- `$onUpdate` runs in the client, only for updates made through Drizzle:
  ([`$onUpdate`](https://orm.drizzle.team/docs/column-types/pg)). A database trigger is the alternative when other
  writers exist.

## DRZ-SCHEMA-04 Pick .default() for database values and $defaultFn() for app values

- **`DRZ-SCHEMA-04`** Use `.default()` for a value the database computes and `.$defaultFn()` for a value only the app can compute.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/column-types/pg

`.default(x)` becomes `DEFAULT x` in the migration and runs in the database
for every insert that omits the column, whoever inserts. `.$defaultFn(fn)`
(alias `.$default`) writes nothing in SQL and runs in the client, only for
inserts made through Drizzle. A JavaScript value passed to `.default()` is
evaluated once, when the schema module loads, and frozen into the migration.

### Bad

```ts
import { integer, pgTable, text, timestamp } from "drizzle-orm/pg-core";

export const sessions = pgTable("sessions", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  createdAt: timestamp({ withTimezone: true }).notNull().default(new Date()),
  token: text().notNull().unique().default(crypto.randomUUID()),
});
```

`generate` writes the date and the uuid of the moment it ran as literals:
every row gets the same `createdAt` and the same `token`, and the second
insert breaks the unique constraint on `token`.

### Good

```ts
import { integer, pgTable, text, timestamp } from "drizzle-orm/pg-core";

export const sessions = pgTable("sessions", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  createdAt: timestamp({ withTimezone: true }).notNull().defaultNow(),
  token: text().notNull().unique().$defaultFn(() => crypto.randomUUID()),
});
```

### Notes

| The value | Use |
| --- | --- |
| a constant (`false`, `0`, `'draft'`) | `.default(value)` |
| the database's clock or a SQL function | `.defaultNow()`, `.default(sql\`gen_random_uuid()\`)`, `uuid().defaultRandom()` |
| something only the app can compute (a prefixed id, a slug) | `.$defaultFn(() => ...)`, knowing other writers must set it themselves |
| a value refreshed on every update | `.$onUpdate(() => ...)`; it also fills inserts when the column has no default |

- Checked on drizzle-kit 0.31.11: the Bad table is written with
  `DEFAULT '<the moment generate ran>'` and `DEFAULT '<one fixed uuid>'`,
  and a `$defaultFn` column has no `DEFAULT` in the SQL.

## DRZ-SCHEMA-05 Use identity columns for generated keys, not serial

- **`DRZ-SCHEMA-05`** Use identity columns for generated keys, never `serial`.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/column-types/pg, https://orm.drizzle.team/docs/sequences

`serial()` is PostgreSQL's legacy auto-increment: a loose sequence that
accepts explicit ids without advancing, so a seed or an import that writes
ids leaves the sequence behind and later inserts collide.
`generatedAlwaysAsIdentity()` is the SQL-standard form the Drizzle docs use;
it rejects an explicit id, and Drizzle drops the column from the insert type.

### Bad

```ts
import { pgTable, serial, text } from "drizzle-orm/pg-core";

export const tags = pgTable("tags", {
  id: serial().primaryKey(),
  name: text().notNull(),
});
```

Checked on PGlite: after `insert ... values (1, 'seeded')`, the next insert
without an id fails with `duplicate key value violates unique constraint "tags_pkey"`.

### Good

```ts
import { integer, pgTable, text } from "drizzle-orm/pg-core";

export const tags = pgTable("tags", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  name: text().notNull(),
});

type NewTag = typeof tags.$inferInsert; // { name: string }: no id to pass by mistake
```

### Notes

- An explicit id into the identity column fails with `cannot insert a
  non-DEFAULT value into column "id"` (checked on PGlite), and the type
  check rejects it first.
- When rows must keep their ids (an import from another system), use
  `.generatedByDefaultAsIdentity()` and reset the sequence after the import.
- `bigint({ mode: "number" }).generatedAlwaysAsIdentity()` for tables past
  2^31 rows; `uuid().defaultRandom()` when ids are created outside the database.
- A table that already uses `serial` is not converted without a migration
  and the person's yes.
- Before 0.34, columns need a name: `integer("id")`. Identity exists since 0.32.

## DRZ-SCHEMA-06 Read row types from the table, never write them by hand

- **`DRZ-SCHEMA-06`** Read row types from the table with `$inferSelect` and `$inferInsert`, never write them by hand.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/goodies

A hand-written row type is a second copy of the schema. It drifts on the
first column change, and it is wrong from the start in the details: a
nullable column reads as `T | null`, not as an optional key; a column with a
default is optional on insert but present on select.

### Bad

```ts
import { integer, pgTable, text, timestamp } from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  email: text().notNull(),
  bio: text(),
  createdAt: timestamp({ withTimezone: true }).notNull().defaultNow(),
});

export type User = { id: number; email: string; bio?: string; createdAt: Date };
export type NewUser = { email: string; bio?: string; createdAt: Date };
```

`User.bio` never holds the `null` the database returns, and `NewUser` forces
callers to invent a `createdAt`.

### Good

```ts
import { integer, pgTable, text, timestamp } from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  email: text().notNull(),
  bio: text(),
  createdAt: timestamp({ withTimezone: true }).notNull().defaultNow(),
});

export type User = typeof users.$inferSelect;  // bio: string | null
export type NewUser = typeof users.$inferInsert; // { email: string; bio?: string | null; createdAt?: Date }
```

### Notes

- A narrower shape is derived, not rewritten: `Pick<User, "id" | "email">`.
- The type of a request body is not the row type; it comes from the Zod
  schema that parsed it (`zod-write`, and `ZOD-PARSE-03`).
- What each helper returns: [Select and insert types](https://orm.drizzle.team/docs/goodies#type-api).

## DRZ-SCHEMA-07 Set the same casing in drizzle.config.ts and in drizzle()

- **`DRZ-SCHEMA-07`** Set the same `casing` in `drizzle.config.ts` and in `drizzle()`.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/sql-schema-declaration, https://orm.drizzle.team/docs/drizzle-config-file

On 0.x, `casing: "snake_case"` maps camelCase keys (`firstName`) to
snake_case columns (`first_name`). It is read in two places that do not
know about each other: `drizzle-kit` uses the config's value to write the
migration, and the runtime client uses its own option to write queries.
Set in one place only, the migration creates `first_name` and every query
asks for `"firstName"`.

### Bad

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

### Good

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

### Notes

- Without `casing`, name each column: `firstName: text("first_name")`. Do not
  mix both styles in one project.
- Every other client the project builds (a test factory, a script, a worker)
  passes the same option. `pushSchema` from `drizzle-kit/api` ignores it, so
  a test database is built from the migration folder instead ([Drizzle ORM](drizzle-orm.md) § 8).
- Adding or changing `casing` on a database that already exists renames
  every column in the next migration, so it needs the person's yes.
- On 1.x the option is gone; casing is set per table with `snakeCase.table`:
  [Drizzle ORM](drizzle-orm.md) § 0.

## DRZ-SCHEMA-08 Index the foreign key columns that queries filter or join on

- **`DRZ-SCHEMA-08`** Index the foreign key columns that queries filter or join on.

Since: drizzle-orm 0.36. Docs: https://orm.drizzle.team/docs/indexes-constraints

PostgreSQL indexes a primary key and a unique column, but not the
referencing side of a foreign key. "Posts of this author", a join from
users to posts, and every `ON DELETE` check on the parent then scan the
whole child table. Declare the index next to the foreign key.

### Bad

```ts
import { integer, pgTable, text } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull().references(() => users.id, { onDelete: "cascade" }),
  title: text().notNull(),
});
```

Checked on PGlite: `pg_indexes` lists `posts_pkey` and nothing on `authorId`.

### Good

```ts
import { index, integer, pgTable, text } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull().references(() => users.id, { onDelete: "cascade" }),
  title: text().notNull(),
}, (t) => [index("posts_author_id_idx").on(t.authorId)]);
```

### Notes

- A composite index or primary key whose first column is the foreign key
  already covers it; do not add a second index that is its prefix.
- When the query also sorts or filters by another column, index both in
  that order: `index("posts_author_created_idx").on(t.authorId, t.createdAt)`.
- A tiny lookup table that is never filtered from the child side can skip it.
- Whether a plan uses the index needs `EXPLAIN` on real data; PGlite does not show it.
- Before 0.36 the third argument returned an object, not an array.
