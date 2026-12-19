---
id: DRZ-SCHEMA-04
title: Pick .default() for database values and $defaultFn() for app values
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/column-types/pg
---

# Pick .default() for database values and $defaultFn() for app values

`.default(x)` becomes `DEFAULT x` in the migration and runs in the database
for every insert that omits the column, whoever inserts. `.$defaultFn(fn)`
(alias `.$default`) writes nothing in SQL and runs in the client, only for
inserts made through Drizzle. A JavaScript value passed to `.default()` is
evaluated once, when the schema module loads, and frozen into the migration.

## Bad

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

## Good

```ts
import { integer, pgTable, text, timestamp } from "drizzle-orm/pg-core";

export const sessions = pgTable("sessions", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  createdAt: timestamp({ withTimezone: true }).notNull().defaultNow(),
  token: text().notNull().unique().$defaultFn(() => crypto.randomUUID()),
});
```

## Notes

| The value | Use |
| --- | --- |
| a constant (`false`, `0`, `'draft'`) | `.default(value)` |
| the database's clock or a SQL function | `.defaultNow()`, `.default(sql\`gen_random_uuid()\`)`, `uuid().defaultRandom()` |
| something only the app can compute (a prefixed id, a slug) | `.$defaultFn(() => ...)`, knowing other writers must set it themselves |
| a value refreshed on every update | `.$onUpdate(() => ...)`; it also fills inserts when the column has no default |

- Checked on drizzle-kit 0.31.11: the Bad table is written with
  `DEFAULT '<the moment generate ran>'` and `DEFAULT '<one fixed uuid>'`,
  and a `$defaultFn` column has no `DEFAULT` in the SQL.
