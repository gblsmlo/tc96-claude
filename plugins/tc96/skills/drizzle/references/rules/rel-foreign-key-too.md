---
id: DRZ-REL-06
title: Back every relation with a foreign key
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/relations
  - https://orm.drizzle.team/docs/indexes-constraints
---

# Back every relation with a foreign key

`relations()` is metadata for relational queries: it writes no SQL and
enforces nothing. Without `.references()` on the column, the database
accepts an `authorId` that points at no user, and the relation whose type
says "always a user" returns `null`.

## Bad

```ts
import { relations } from "drizzle-orm";
import { integer, pgTable } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull(),
});

export const postsRelations = relations(posts, ({ one }) => ({
  author: one(users, { fields: [posts.authorId], references: [users.id] }),
}));
```

Checked on 0.45.4 with PGlite: inserting a post with `authorId: 999`
succeeds, and `with: { author: true }` returns `author: null` although its
type is the user row.

## Good

```ts
import { relations } from "drizzle-orm";
import { index, integer, pgTable } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull().references(() => users.id, { onDelete: "cascade" }),
}, (t) => [index("posts_author_id_idx").on(t.authorId)]);

export const postsRelations = relations(posts, ({ one }) => ({
  author: one(users, { fields: [posts.authorId], references: [users.id] }),
}));
```

## Notes

- Pick `onDelete` on purpose: `cascade` removes the children, `set null`
  needs a nullable column, the default (`no action`) refuses the delete.
- A violated foreign key arrives as `DrizzleQueryError` with
  `cause.code === "23503"` (`connection.md § Errors from the database`).
- Some setups (PlanetScale-style databases, cross-database links) cannot
  have the key; the code then checks existence itself.
