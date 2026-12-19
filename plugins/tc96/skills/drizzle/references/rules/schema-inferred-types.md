---
id: DRZ-SCHEMA-06
title: Read row types from the table, never write them by hand
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/goodies
---

# Read row types from the table, never write them by hand

A hand-written row type is a second copy of the schema. It drifts on the
first column change, and it is wrong from the start in the details: a
nullable column reads as `T | null`, not as an optional key; a column with a
default is optional on insert but present on select.

## Bad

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

## Good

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

## Notes

- A narrower shape is derived, not rewritten: `Pick<User, "id" | "email">`.
- The type of a request body is not the row type; it comes from the Zod
  schema that parsed it (`drizzle-zod`, and `../../../zod/references/rules/parse-infer-types.md`).
- What each helper returns: `schema.md § Types read from the schema`.
