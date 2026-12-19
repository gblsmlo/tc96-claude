---
id: DRZ-SCHEMA-08
title: Index the foreign key columns that queries filter or join on
since: "0.36"
docs:
  - https://orm.drizzle.team/docs/indexes-constraints
---

# Index the foreign key columns that queries filter or join on

PostgreSQL indexes a primary key and a unique column, but not the
referencing side of a foreign key. "Posts of this author", a join from
users to posts, and every `ON DELETE` check on the parent then scan the
whole child table. Declare the index next to the foreign key.

## Bad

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

## Good

```ts
import { index, integer, pgTable, text } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull().references(() => users.id, { onDelete: "cascade" }),
  title: text().notNull(),
}, (t) => [index("posts_author_id_idx").on(t.authorId)]);
```

## Notes

- A composite index or primary key whose first column is the foreign key
  already covers it; do not add a second index that is its prefix.
- When the query also sorts or filters by another column, index both in
  that order: `index("posts_author_created_idx").on(t.authorId, t.createdAt)`.
- A tiny lookup table that is never filtered from the child side can skip it.
- Whether a plan uses the index needs `EXPLAIN` on real data; PGlite does not show it.
- Before 0.36 the third argument returned an object, not an array.
