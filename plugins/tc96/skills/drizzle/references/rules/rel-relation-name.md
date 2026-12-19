---
id: DRZ-REL-04
title: Name each relation when two tables are linked twice
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/relations
---

# Name each relation when two tables are linked twice

A post with an author and a reviewer has two foreign keys to `users`. With
two paths, Drizzle cannot tell which `many()` matches which `one()`. The
same `relationName` on both ends of each pair tells it.

## Bad

```ts
import { relations } from "drizzle-orm";
import { integer, pgTable } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull().references(() => users.id),
  reviewerId: integer().references(() => users.id),
});

export const usersRelations = relations(users, ({ many }) => ({
  authored: many(posts),
  reviewed: many(posts),
}));
export const postsRelations = relations(posts, ({ one }) => ({
  author: one(users, { fields: [posts.authorId], references: [users.id] }),
  reviewer: one(users, { fields: [posts.reviewerId], references: [users.id] }),
}));
```

Checked on 0.45.4: `with: { authored: true }` throws `There are multiple
relations between "posts" and "users". Please specify relation name`.

## Good

```ts
import { relations } from "drizzle-orm";
import { integer, pgTable } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull().references(() => users.id),
  reviewerId: integer().references(() => users.id),
});

export const usersRelations = relations(users, ({ many }) => ({
  authored: many(posts, { relationName: "author" }),
  reviewed: many(posts, { relationName: "reviewer" }),
}));
export const postsRelations = relations(posts, ({ one }) => ({
  author: one(users, { fields: [posts.authorId], references: [users.id], relationName: "author" }),
  reviewer: one(users, { fields: [posts.reviewerId], references: [users.id], relationName: "reviewer" }),
}));
```

## Notes

- A self relation (a user's inviter and the users they invited) is the same
  case: two ends on one table, one name.
- On 1.x the name is the `alias` option of `r.one`/`r.many` (present in
  1.0.0-rc.6), set alike on both ends.
