---
id: DRZ-REL-03
title: Model many-to-many through an explicit junction table
since: "0.36"
docs:
  - https://orm.drizzle.team/docs/relations
---

# Model many-to-many through an explicit junction table

On 0.x there is no many-to-many primitive. Two `many()` pointing at each
other have no column to join on and the query throws. The link is a table
of its own, with a foreign key to each side, a composite primary key, and
two one-to-many relations.

## Bad

```ts
import { relations } from "drizzle-orm";
import { integer, pgTable } from "drizzle-orm/pg-core";

export const users = pgTable("users", { id: integer().primaryKey().generatedAlwaysAsIdentity() });
export const groups = pgTable("groups", { id: integer().primaryKey().generatedAlwaysAsIdentity() });

export const usersRelations = relations(users, ({ many }) => ({ groups: many(groups) }));
export const groupsRelations = relations(groups, ({ many }) => ({ users: many(users) }));
```

Checked on 0.45.4: `with: { groups: true }` throws `There is not enough information to infer relation "users.groups"`.

## Good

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

## Notes

- The primary key covers lookups by `userId`; the extra index covers
  `groupId` (`schema-index-foreign-keys.md`).
- Reading through the junction and flattening the result is `drizzle-query`'s.
- On 1.x, `.through()` declares the relation across the junction and `with`
  skips it: `relations.md § The 1.x API: defineRelations()`. The junction
  table itself stays.
