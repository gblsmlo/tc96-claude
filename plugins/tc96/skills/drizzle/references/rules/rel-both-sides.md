---
id: DRZ-REL-01
title: Declare each relation on both tables
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/relations
---

# Declare each relation on both tables

On 0.x, a `many()` has no columns of its own: it finds them in the
matching `one()` with `fields` and `references` on the other table. A
`many()` with no matching `one()` cannot be resolved, and the query that
uses it throws.

## Bad

```ts
import { relations } from "drizzle-orm";
import { integer, pgTable } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull().references(() => users.id),
});

export const usersRelations = relations(users, ({ many }) => ({
  posts: many(posts),
}));
```

Checked on 0.45.4: `db.query.users.findMany({ with: { posts: true } })`
throws `There is not enough information to infer relation "users.posts"`.

## Good

```ts
import { relations } from "drizzle-orm";
import { integer, pgTable } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull().references(() => users.id),
});

export const usersRelations = relations(users, ({ many }) => ({
  posts: many(posts),
}));
export const postsRelations = relations(posts, ({ one }) => ({
  author: one(users, { fields: [posts.authorId], references: [users.id] }),
}));
```

## Notes

- A `one()` with `fields` works alone for its own direction; the rule is
  about the `many()` that needs it.
- Which side holds `fields`: `rel-fields-on-fk-side.md`.
- On 1.x, `defineRelations` resolves the reverse `many` from the `one`
  declared with `from`/`to`: `relations.md § The 1.x API: defineRelations()`.
