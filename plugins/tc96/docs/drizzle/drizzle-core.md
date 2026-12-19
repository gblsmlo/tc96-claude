---
title: Drizzle core
kind: guide
description: "The rules every Drizzle project follows: the version line, exported tables, the shape of a data-access function and one client per process."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: DRZ-CORE
aliases: []
---

# Drizzle core

Rules `DRZ-CORE-*`. The index of every `DRZ-*` family is [README.md](README.md).

## Contents

1. DRZ-CORE-01 Write the API of the line the project is on
2. DRZ-CORE-02 Export every table, enum and PostgreSQL schema from the schema module
3. DRZ-CORE-03 Take the database first, then one typed input object
4. DRZ-CORE-04 Create the client once per process and import it

## DRZ-CORE-01 Write the API of the line the project is on

- **`DRZ-CORE-01`** Write the API of the Drizzle line (0.x or 1.x) the project is on, found from the project's own dependencies, never from the live documentation.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/upgrade-v1, https://orm.drizzle.team/docs/relations-v1-v2

Drizzle's 0.x line (`npm i drizzle-orm`) and 1.x line (`@rc`/`@beta`) differ
in relations, relational filters, casing and the migration folder, and code
for one does not compile on the other. The official site shows 1.x at the
same URLs that 0.x projects used, so an agent that writes from the docs
writes 1.x code into a 0.x project. The project decides, never the docs.

### Bad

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

### Good

```ts
// package.json: "drizzle-orm": "^0.45.0"; the installed drizzle-orm is 0.45.4, so the line is 0.x
import { relations } from "drizzle-orm";
import { posts, users } from "./schema";

export const postsRelations = relations(posts, ({ one }) => ({
  author: one(users, { fields: [posts.authorId], references: [users.id] }),
}));
```

### Notes

- The line is the major of `drizzle-orm`: `0` is 0.x, `1` (also `1.0.0-rc.N`
  and `-beta.N`) is 1.x. Sources, in order: `node_modules/drizzle-orm/package.json`,
  the lockfile, the range in `package.json` (the `rc` and `beta` tags are 1.x).
  A `catalog:` or `workspace:` entry is read from the workspace root or
  `bun pm ls drizzle-orm`.
- Signs that code was written for the other line: `defineRelations`,
  `r.one.<table>({ from, to })`, an RQB `where: { id: 1 }` object and
  `snakeCase.table(...)` are 1.x; `relations()` from `"drizzle-orm"`,
  `fields`/`references` and `casing` on `drizzle()` are 0.x.
- The reverse fails too: on 1.0.0-rc.6, `relations` is not exported from
  `"drizzle-orm"` (only from `"drizzle-orm/_relations"`), and the 1.x
  drivers ignore it.
- Every 1.x difference: [Drizzle ORM](drizzle-orm.md) § 0, What changes on 1.x.

## DRZ-CORE-02 Export every table, enum and PostgreSQL schema from the schema module

- **`DRZ-CORE-02`** Export every table, enum and PostgreSQL schema from the schema module that `drizzle-kit` reads.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/sql-schema-declaration, https://orm.drizzle.team/docs/drizzle-kit-generate

`drizzle-kit` imports the files named by `schema` in its config and reads
their exports; a table, a `pgEnum` or a `pgSchema` that is declared but not
exported does not exist for it. A missing table means no `CREATE TABLE`; a
missing enum is worse, because the table that uses it is still created with
a column of type `"status"` that nothing creates, and the migration fails
when applied.

### Bad

```ts
import { integer, pgEnum, pgTable, text } from "drizzle-orm/pg-core";

const statusEnum = pgEnum("status", ["draft", "published"]);

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  status: statusEnum().notNull().default("draft"),
});

const auditLog = pgTable("audit_log", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  entry: text().notNull(),
});
```

`generate` writes `CREATE TABLE "posts"` with `"status" "status"` and no
`CREATE TYPE`, and nothing for `audit_log`.

### Good

```ts
import { integer, pgEnum, pgTable, text } from "drizzle-orm/pg-core";

export const statusEnum = pgEnum("status", ["draft", "published"]);

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  status: statusEnum().notNull().default("draft"),
});

export const auditLog = pgTable("audit_log", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  entry: text().notNull(),
});
```

### Notes

- Checked on drizzle-kit 0.31.11 through its API (`generateDrizzleJson` on
  the exports): the unexported enum gives no `CREATE TYPE`, the unexported
  `pgSchema("billing")` gives no `CREATE SCHEMA "billing"`.
- With the schema split in files, `schema/index.ts` re-exports each file;
  the runtime client needs that object too (`DRZ-REL-05`).


## DRZ-CORE-03 Take the database first, then one typed input object

- **`DRZ-CORE-03`** A data-access function takes the database as its first parameter, and everything else as one typed input object when there are two or more inputs, an optional input or two inputs of the same type.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/transactions

A data-access function receives the database as its first parameter, so
tests pass a PGlite client and transactions pass `tx`. Everything else
arrives as one typed object whenever there are two or more inputs, an
optional input or two inputs of the same type. Positional ids of the same
type swap silently: the call compiles and acts on the wrong row.

### Bad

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

### Good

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

### Notes

| Stays positional | Becomes an object |
| --- | --- |
| one required input with one obvious meaning: `getPost(db, slug)` | two or more inputs, an optional one, two of the same type, a boolean flag |

- Defaults go in the destructuring: `{ cursor = null, pageSize = 20 }: FeedInput = {}`.
  They apply to `undefined`, not to `null`.
- A parsed request body is already an object: pass it whole.
- A function a transaction also calls takes a type that both `db` and `tx`
  satisfy instead of `Database`: [Drizzle ORM](drizzle-orm.md) § 10.
- An object literal rejects unknown keys; a variable with extra keys passes.

## DRZ-CORE-04 Create the client once per process and import it

- **`DRZ-CORE-04`** Create the Drizzle client once per process, at module scope, and import it; never build it inside a request handler.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/connect-overview, https://orm.drizzle.team/docs/get-started-postgresql

`drizzle({ client: pool })` and `drizzle(url)` sit on a connection pool.
A client built inside a request handler opens a new pool per request:
connections pile up until PostgreSQL refuses new ones (`max_connections`,
100 by default), and each request pays the connection handshake. One module
creates the client at module scope; every caller imports it.

### Bad

```ts
import { eq } from "drizzle-orm";
import { drizzle } from "drizzle-orm/node-postgres";
import { integer, pgTable, text } from "drizzle-orm/pg-core";
import { Pool } from "pg";

const users = pgTable("users", { id: integer().primaryKey(), name: text().notNull() });

export async function handleGetUser(request: Request) {
  const db = drizzle({ client: new Pool({ connectionString: process.env.DATABASE_URL }) });
  const id = Number(new URL(request.url).searchParams.get("id"));
  const [user] = await db.select().from(users).where(eq(users.id, id));
  return Response.json(user ?? null);
}
```

### Good

```ts
import { eq } from "drizzle-orm";
import { drizzle } from "drizzle-orm/node-postgres";
import { integer, pgTable, text } from "drizzle-orm/pg-core";
import { Pool } from "pg";

const users = pgTable("users", { id: integer().primaryKey(), name: text().notNull() });

// src/db/client.ts: module scope, evaluated once per process
export const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 10 });
export const db = drizzle({ client: pool });
export type Database = typeof db;

// a data-access function receives it (DRZ-CORE-03)
export async function getUser(db: Database, id: number) {
  const [user] = await db.select().from(users).where(eq(users.id, id));
  return user;
}
```

### Notes

- The Bad request also parses its query string by hand; that is a Zod
  boundary concern (`ZOD-PARSE-04`).
- Serverless runtimes keep module scope between warm invocations, so the
  same rule holds; size `max` to the database's limit divided by the
  number of instances, or put a pooler in front.
- Close the pool on shutdown and after tests: `await pool.end()`.
- Tests build their own client per test through a factory: [Drizzle ORM](drizzle-orm.md) § 8, The test database.
- Not reproduced here: exhausting a real server's connections needs a
  server; the limit is PostgreSQL's documented default.
