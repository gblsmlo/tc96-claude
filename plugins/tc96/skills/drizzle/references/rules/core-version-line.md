---
id: DRZ-CORE-01
title: Write the API of the line the project is on
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/upgrade-v1
  - https://orm.drizzle.team/docs/relations-v1-v2
---

# Write the API of the line the project is on

Drizzle's 0.x line (`npm i drizzle-orm`) and 1.x line (`@rc`/`@beta`) differ
in relations, relational filters, casing and the migration folder, and code
for one does not compile on the other. The official site shows 1.x at the
same URLs that 0.x projects used, so an agent that writes from the docs
writes 1.x code into a 0.x project. The project decides, never the docs.

## Bad

It does not compile on 0.45.4 (`"drizzle-orm"` has no exported member `defineRelations`), which is the point:

<!-- nocheck -->
```ts
// package.json: "drizzle-orm": "^0.45.0"; the code was copied from the live docs
import { defineRelations } from "drizzle-orm";
import * as schema from "./schema";

export const relations = defineRelations(schema, (r) => ({
  posts: { author: r.one.users({ from: r.posts.authorId, to: r.users.id }) },
}));
```

## Good

```ts
// package.json: "drizzle-orm": "^0.45.0"; project.md § 1 printed "line 0.x"
import { relations } from "drizzle-orm";
import { posts, users } from "./schema";

export const postsRelations = relations(posts, ({ one }) => ({
  author: one(users, { fields: [posts.authorId], references: [users.id] }),
}));
```

## Notes

- Find the line with the script of `project.md § 1`; its signs table lists
  what each line's code looks like.
- The reverse fails too: on 1.0.0-rc.6, `relations` is not exported from
  `"drizzle-orm"` (only from `"drizzle-orm/_relations"`), and the 1.x
  drivers ignore it.
- Every 1.x difference and the section it changes: `v1.md § What changes`.
