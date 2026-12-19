---
description: How tables are declared as related for Relational Queries on the 0.x and 1.x lines.
docs:
  - https://orm.drizzle.team/docs/relations
  - https://orm.drizzle.team/docs/relations-v2
  - https://orm.drizzle.team/docs/relations-v1-v2
---

# Relations

Scope: how tables are declared as related so that Relational Queries
(`db.query.<table>.findMany({ with })`) can nest them, on both lines. How to
write those queries: `drizzle-query`. A relation is metadata for the query
builder only: it creates no foreign key and no SQL
([rules/rel-foreign-key-too.md](rules/rel-foreign-key-too.md)).

## The 0.x API: relations()

`relations` comes from `"drizzle-orm"`, one call per table, exported from the
schema module.

```ts
import { relations } from "drizzle-orm";
import { integer, pgTable, text } from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  invitedBy: integer(),
});
export const profiles = pgTable("profiles", {
  userId: integer().primaryKey().references(() => users.id),
  bio: text(),
});
export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  authorId: integer().notNull().references(() => users.id),
});

export const usersRelations = relations(users, ({ one, many }) => ({
  posts: many(posts),
  profile: one(profiles),
  inviter: one(users, { fields: [users.invitedBy], references: [users.id] }),
}));
export const profilesRelations = relations(profiles, ({ one }) => ({
  user: one(users, { fields: [profiles.userId], references: [users.id] }),
}));
export const postsRelations = relations(posts, ({ one }) => ({
  author: one(users, { fields: [posts.authorId], references: [users.id] }),
}));
```

| Shape | Declare | Rule |
| --- | --- | --- |
| one-to-many | `many(child)` on the parent, `one(parent, { fields, references })` on the child | [rules/rel-both-sides.md](rules/rel-both-sides.md), [rules/rel-fields-on-fk-side.md](rules/rel-fields-on-fk-side.md) |
| one-to-one, key on the other table | `one(other)` with no options; it reads as `T \| null` | same |
| one-to-one, key on this table | `one(other, { fields, references })` | same |
| self relation | `one(sameTable, { fields, references })` | add `relationName` when there are two |
| many-to-many | a junction table with two `one()` relations, `many(junction)` on both ends | [rules/rel-junction-table.md](rules/rel-junction-table.md) |
| two relations to the same table | `relationName: "<name>"` on both sides of each pair | [rules/rel-relation-name.md](rules/rel-relation-name.md) |

The type of a `one()` with `fields` on a `notNull()` column is the related
row, never `null`; without a real foreign key a dangling id still reads as
`null` at runtime ([rules/rel-foreign-key-too.md](rules/rel-foreign-key-too.md)).

## The 1.x API: defineRelations()

On 1.x, `relations()` is no longer exported from `"drizzle-orm"` (it stays in
`"drizzle-orm/_relations"` for the move, and the 1.x drivers no longer read
it). One `defineRelations` call declares every relation; `from`/`to`
replace `fields`/`references`, and a many-to-many skips the junction with
`.through()` (compiled against drizzle-orm 1.0.0-rc.6, not 0.x):

<!-- nocheck -->
```ts
import { defineRelations } from "drizzle-orm";
import * as schema from "./schema";

export const relations = defineRelations(schema, (r) => ({
  users: {
    posts: r.many.posts(),
    groups: r.many.groups({
      from: r.users.id.through(r.usersToGroups.userId),
      to: r.groups.id.through(r.usersToGroups.groupId),
    }),
  },
  posts: {
    author: r.one.users({ from: r.posts.authorId, to: r.users.id }),
  },
}));
```

A relation is declared once: the reverse `many` needs no `from`/`to` when
only one path exists. Large schemas split it with `defineRelationsPart`.
`drizzle-kit pull` on 1.x writes a `relations.ts` from the database, which
is the documented start for moving 0.x relations over.

## Registering relations in the client

The relational API reads only what the client was given:

| Line | Pass | Without it |
| --- | --- | --- |
| 0.x | `drizzle({ client, schema })`, where `schema` holds the tables **and** the `relations()` exports | no `schema`: `db.query.posts` is `undefined`; tables only: `with` throws `undefined is not an object (evaluating 'relation.referencedTable')` on 0.45.4 under Bun |
| 1.x | `drizzle({ client, relations })` | `db.query` has no tables |

The usual 0.x wiring is `import * as schema from "./schema"`, where
`schema/index.ts` re-exports the table files and the relations file. The
rule: [rules/rel-register-in-client.md](rules/rel-register-in-client.md).

## Reading related rows

`db.query.<table>.findMany({ with: { posts: true } })` issues one SQL
statement however deep `with` goes. Filters, `columns`, `extras`, pagination
and the N+1 cases are `drizzle-query`'s. The 1.x object `where`
(`where: { id: 1 }`) replaces the 0.x callback; how to write each is in
`drizzle-query`.
