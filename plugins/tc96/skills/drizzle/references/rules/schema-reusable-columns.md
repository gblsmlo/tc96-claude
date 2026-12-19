---
id: DRZ-SCHEMA-03
title: Declare shared columns once and spread them
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/sql-schema-declaration
---

# Declare shared columns once and spread them

Columns that every table carries (timestamps, soft delete, a tenant id)
drift when each table declares them: one gets `withTimezone`, another
forgets `notNull`, a third has no `$onUpdate`. One object of column
builders, spread into each table, keeps them identical.

## Bad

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

## Good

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

## Notes

- Spreading the same builders into two tables is safe: each table builds
  its own column objects (checked on 0.45.4: `users.createdAt !== posts.createdAt`,
  and inserts into both fill their own values).
- `$onUpdate` runs in the client, only for updates made through Drizzle:
  `schema.md § Modifiers`. A database trigger is the alternative when other
  writers exist.
