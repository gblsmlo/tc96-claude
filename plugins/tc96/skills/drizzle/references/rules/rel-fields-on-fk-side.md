---
id: DRZ-REL-02
title: Put fields and references on the table that holds the foreign key
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/relations
---

# Put fields and references on the table that holds the foreign key

`one(other, { fields, references })` says "my `fields` point at
`references`". It belongs on the table whose column holds the key
(`posts.authorId`). Written from the parent's side, it describes a
one-to-one that does not exist, and a user with many posts reads as having
one.

## Bad

```ts
import { relations } from "drizzle-orm";
import { integer, pgTable } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull().references(() => users.id),
});

export const usersRelations = relations(users, ({ one }) => ({
  post: one(posts, { fields: [users.id], references: [posts.authorId] }),
}));
```

Checked on 0.45.4: a user with two posts reads as `{ ..., post: { id: 1, authorId: 1 } }`,
the second post silently missing.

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

- A real one-to-one (a profile per user) puts `fields` on the table with the
  key (`profiles.userId`) and a bare `one(profiles)` on the other side, which
  reads as `T | null`.
