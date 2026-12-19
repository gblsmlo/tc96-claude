---
id: DRZ-SCHEMA-02
title: Annotate a self-referencing foreign key with AnyPgColumn
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/indexes-constraints
---

# Annotate a self-referencing foreign key with AnyPgColumn

A table whose column references the same table (a parent comment, an
inviter, a manager) uses itself inside its own declaration. TypeScript has
not finished inferring the table at that point, so the callback's return
type has to be written down.

## Bad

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

## Good

```ts
import { integer, pgTable, type AnyPgColumn } from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  invitedBy: integer().references((): AnyPgColumn => users.id, { onDelete: "set null" }),
});
```

## Notes

- Only the self reference needs it; a reference to another table does not.
- The alternative is a table-level `foreignKey({ columns: [t.invitedBy], foreignColumns: [t.id] })`
  in the third argument of `pgTable`, which needs no annotation.
- The relation for `with` is a separate declaration: `relations.md § The 0.x API: relations()`.
