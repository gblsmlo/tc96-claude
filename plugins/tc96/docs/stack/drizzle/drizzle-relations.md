---
title: Drizzle relations
kind: guide
description: "The rules for declaring Drizzle relations: both sides, foreign keys, junction tables, relation names and registering them in the client."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: DRZ-REL
aliases: []
---

# Drizzle relations

Rules `DRZ-REL-*`. The index of every `DRZ-*` family is [README.md](README.md).

## Contents

1. DRZ-REL-01 Declare each relation on both tables
2. DRZ-REL-02 Put fields and references on the table that holds the foreign key
3. DRZ-REL-03 Model many-to-many through an explicit junction table
4. DRZ-REL-04 Name each relation when two tables are linked twice
5. DRZ-REL-05 Pass the tables and the relations to the client
6. DRZ-REL-06 Back every relation with a foreign key

## DRZ-REL-01 Declare each relation on both tables

- **`DRZ-REL-01`** Declare each relation on both tables.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/relations

On 0.x, a `many()` has no columns of its own: it finds them in the
matching `one()` with `fields` and `references` on the other table. A
`many()` with no matching `one()` cannot be resolved, and the query that
uses it throws.

### Bad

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

### Good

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

### Notes

- A `one()` with `fields` works alone for its own direction; the rule is
  about the `many()` that needs it.
- Which side holds `fields`: `DRZ-REL-02`.
- On 1.x, `defineRelations` resolves the reverse `many` from the `one`
  declared with `from`/`to` ([Relations v2](https://orm.drizzle.team/docs/relations-v2)).

## DRZ-REL-02 Put fields and references on the table that holds the foreign key

- **`DRZ-REL-02`** Put `fields` and `references` of a `one()` on the table that holds the foreign key.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/relations

`one(other, { fields, references })` says "my `fields` point at
`references`". It belongs on the table whose column holds the key
(`posts.authorId`). Written from the parent's side, it describes a
one-to-one that does not exist, and a user with many posts reads as having
one.

### Bad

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

### Good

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

### Notes

- A real one-to-one (a profile per user) puts `fields` on the table with the
  key (`profiles.userId`) and a bare `one(profiles)` on the other side, which
  reads as `T | null`.

## DRZ-REL-03 Model many-to-many through an explicit junction table

- **`DRZ-REL-03`** Model many-to-many through an explicit junction table.

Since: drizzle-orm 0.36. Docs: https://orm.drizzle.team/docs/relations

On 0.x there is no many-to-many primitive. Two `many()` pointing at each
other have no column to join on and the query throws. The link is a table
of its own, with a foreign key to each side, a composite primary key, and
two one-to-many relations.

### Bad

```ts
import { relations } from "drizzle-orm";
import { integer, pgTable } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const groups = pgTable("groups", { id: integer().primaryKey().generatedAlwaysAsIdentity() });

export const usersRelations = relations(users, ({ many }) => ({ groups: many(groups) }));
export const groupsRelations = relations(groups, ({ many }) => ({ users: many(users) }));
```

Checked on 0.45.4: `with: { groups: true }` throws `There is not enough information to infer relation "users.groups"`.

### Good

```ts
import { relations } from "drizzle-orm";
import { index, integer, pgTable, primaryKey } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const groups = pgTable("groups", { id: integer().primaryKey().generatedAlwaysAsIdentity() });

export const usersToGroups = pgTable("users_to_groups", {
  userId: integer().notNull().references(() => users.id, { onDelete: "cascade" }),
  groupId: integer().notNull().references(() => groups.id, { onDelete: "cascade" }),
}, (t) => [
  primaryKey({ columns: [t.userId, t.groupId] }),
  index("users_to_groups_group_id_idx").on(t.groupId),
]);

export const usersRelations = relations(users, ({ many }) => ({ usersToGroups: many(usersToGroups) }));
export const groupsRelations = relations(groups, ({ many }) => ({ usersToGroups: many(usersToGroups) }));
export const usersToGroupsRelations = relations(usersToGroups, ({ one }) => ({
  user: one(users, { fields: [usersToGroups.userId], references: [users.id] }),
  group: one(groups, { fields: [usersToGroups.groupId], references: [groups.id] }),
}));
```

### Notes

- The primary key covers lookups by `userId`; the extra index covers
  `groupId` (`DRZ-SCHEMA-08`).
- Reading through the junction and flattening the result is [Drizzle - Reads and Relations](drizzle-reads-and-relations.md)'s (no skill).
- On 1.x, `.through()` declares the relation across the junction and `with`
  skips it ([Relations v2](https://orm.drizzle.team/docs/relations-v2)). The junction
  table itself stays.

## DRZ-REL-04 Name each relation when two tables are linked twice

- **`DRZ-REL-04`** Give the same `relationName` to both ends of each relation when two tables are linked more than once.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/relations

A post with an author and a reviewer has two foreign keys to `users`. With
two paths, Drizzle cannot tell which `many()` matches which `one()`. The
same `relationName` on both ends of each pair tells it.

### Bad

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

### Good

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

### Notes

- A self relation (a user's inviter and the users they invited) is the same
  case: two ends on one table, one name.
- On 1.x the name is the `alias` option of `r.one`/`r.many` (present in
  1.0.0-rc.6), set alike on both ends.

## DRZ-REL-05 Pass the tables and the relations to the client

- **`DRZ-REL-05`** Pass the tables and the relations to the client.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/rqb, https://orm.drizzle.team/docs/relations

`db.query.<table>` only knows what was passed to `drizzle()`. Tables
without their `relations()` give a `db.query` whose `with` throws with a
message that names neither the relation nor the fix; no `schema` at all
leaves `db.query.<table>` undefined.

### Bad

```ts
import { drizzle } from "drizzle-orm/node-postgres";
import { posts, users } from "./schema";

export const db = drizzle(process.env.DATABASE_URL!, { schema: { users, posts } });
```

Checked on 0.45.4 under Bun: `db.query.posts.findMany({ with: { author: true } })`
throws `undefined is not an object (evaluating 'relation.referencedTable')`
(Node words the same `TypeError` differently).

### Good

```ts
import { drizzle } from "drizzle-orm/node-postgres";
import * as schema from "./schema";

export const db = drizzle(process.env.DATABASE_URL!, { schema });
```

### Notes

- `./schema` exports, or re-exports from its files, every table and every
  `relations()` object. A new relations file is added to that index.
- A test that builds the client through the same factory catches a missing
  export ([Drizzle ORM](drizzle-orm.md) § 8).
- On 1.x the client takes `relations` instead ([Drizzle ORM](drizzle-orm.md) § 0).

## DRZ-REL-06 Back every relation with a foreign key

- **`DRZ-REL-06`** Back every relation with a foreign key.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/relations, https://orm.drizzle.team/docs/indexes-constraints

`relations()` is metadata for relational queries: it writes no SQL and
enforces nothing. Without `.references()` on the column, the database
accepts an `authorId` that points at no user, and the relation whose type
says "always a user" returns `null`.

### Bad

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

### Good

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

### Notes

- Pick `onDelete` on purpose: `cascade` removes the children, `set null`
  needs a nullable column, the default (`no action`) refuses the delete.
- A violated foreign key arrives as `DrizzleQueryError` with
  `cause.code === "23503"` ([Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 4.4).
- Some setups (PlanetScale-style databases, cross-database links) cannot
  have the key; the code then checks existence itself.
