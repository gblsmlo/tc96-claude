---
id: DRZ-REL-05
title: Pass the tables and the relations to the client
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/rqb
  - https://orm.drizzle.team/docs/relations
---

# Pass the tables and the relations to the client

`db.query.<table>` only knows what was passed to `drizzle()`. Tables
without their `relations()` give a `db.query` whose `with` throws with a
message that names neither the relation nor the fix; no `schema` at all
leaves `db.query.<table>` undefined.

## Bad

```ts
import { drizzle } from "drizzle-orm/node-postgres";
import { posts, users } from "./schema";

export const db = drizzle(process.env.DATABASE_URL!, { schema: { users, posts } });
```

Checked on 0.45.4 under Bun: `db.query.posts.findMany({ with: { author: true } })`
throws `undefined is not an object (evaluating 'relation.referencedTable')`
(Node words the same `TypeError` differently).

## Good

```ts
import { drizzle } from "drizzle-orm/node-postgres";
import * as schema from "./schema";

export const db = drizzle(process.env.DATABASE_URL!, { schema });
```

## Notes

- `./schema` exports, or re-exports from its files, every table and every
  `relations()` object. A new relations file is added to that index.
- A test that builds the client through the same factory catches a missing
  export (`testing.md § The test database`).
- On 1.x the client takes `relations` instead: `relations.md § Registering relations in the client`.
