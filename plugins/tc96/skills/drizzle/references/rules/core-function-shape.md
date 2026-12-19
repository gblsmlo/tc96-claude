---
id: DRZ-CORE-03
title: Take the database first, then one typed input object
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/transactions
---

# Take the database first, then one typed input object

A data-access function receives the database as its first parameter, so
tests pass a PGlite client and transactions pass `tx`. Everything else
arrives as one typed object whenever there are two or more inputs, an
optional input or two inputs of the same type. Positional ids of the same
type swap silently: the call compiles and acts on the wrong row.

## Bad

```ts
import { and, eq } from "drizzle-orm";
import { drizzle } from "drizzle-orm/node-postgres";
import { boolean, integer, pgTable } from "drizzle-orm/pg-core";

const posts = pgTable("posts", {
  id: integer().primaryKey(),
  authorId: integer().notNull(),
  published: boolean().notNull().default(false),
});
const db = drizzle(process.env.DATABASE_URL!);
type Database = typeof db;

export async function publishPost(db: Database, postId: number, authorId: number) {
  return db.update(posts).set({ published: true })
    .where(and(eq(posts.id, postId), eq(posts.authorId, authorId))).returning();
}

const session = { userId: 3 };
await publishPost(db, session.userId, 10); // swapped: compiles, updates nothing or the wrong row
```

## Good

```ts
import { and, eq } from "drizzle-orm";
import { drizzle } from "drizzle-orm/node-postgres";
import { boolean, integer, pgTable } from "drizzle-orm/pg-core";

const posts = pgTable("posts", {
  id: integer().primaryKey(),
  authorId: integer().notNull(),
  published: boolean().notNull().default(false),
});
const db = drizzle(process.env.DATABASE_URL!);
type Database = typeof db;

export type PublishPostInput = { postId: number; authorId: number };

export async function publishPost(db: Database, { postId, authorId }: PublishPostInput) {
  return db.update(posts).set({ published: true })
    .where(and(eq(posts.id, postId), eq(posts.authorId, authorId))).returning();
}

const session = { userId: 3 };
await publishPost(db, { postId: 10, authorId: session.userId });
```

## Notes

| Stays positional | Becomes an object |
| --- | --- |
| one required input with one obvious meaning: `getPost(db, slug)` | two or more inputs, an optional one, two of the same type, a boolean flag |

- Defaults go in the destructuring: `{ cursor = null, pageSize = 20 }: FeedInput = {}`.
  They apply to `undefined`, not to `null`.
- A parsed request body is already an object: pass it whole.
- A function a transaction also calls takes `Executor` instead of
  `Database`: `connection.md § Typing what receives the client`.
- An object literal rejects unknown keys; a variable with extra keys passes.
