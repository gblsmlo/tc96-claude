---
description: Which PostgreSQL driver goes with which import, creating the client once, its types and database errors.
docs:
  - https://orm.drizzle.team/docs/connect-overview
  - https://orm.drizzle.team/docs/get-started-postgresql
  - https://orm.drizzle.team/docs/connect-pglite
  - https://orm.drizzle.team/docs/connect-bun-sql
  - https://orm.drizzle.team/docs/transactions
---

# Connection: drivers, the client and its types

Scope: which PostgreSQL driver goes with which import, how the client is
created once and typed, and the shape every data-access function takes.
Checked on drizzle-orm 0.45.4; on 1.x see [v1.md](v1.md) § Client.

## Drivers

| Driver package | Import `drizzle` from | Use when |
| --- | --- | --- |
| `pg` (+ `@types/pg`) | `drizzle-orm/node-postgres` | a long-running server on Node or Bun; the default choice |
| `postgres` | `drizzle-orm/postgres-js` | the project already uses postgres.js; it prepares statements by default, which a transaction-mode pooler (PgBouncer, Supavisor) rejects: pass `prepare: false` to `postgres()` there |
| none (Bun's built-in `SQL`) | `drizzle-orm/bun-sql` | Bun only, no driver dependency |
| `@neondatabase/serverless` | `drizzle-orm/neon-http` or `drizzle-orm/neon-serverless` | Neon from an edge or serverless runtime |
| `@electric-sql/pglite` | `drizzle-orm/pglite` | tests and local tools: PostgreSQL in-process, one connection ([testing.md](testing.md)) |

## The client module

One module creates the client, once per process, and exports it with its
type ([rules/core-one-client.md](rules/core-one-client.md)):

```ts
// src/db/client.ts
import { drizzle } from "drizzle-orm/node-postgres";
import { Pool } from "pg";
import { z } from "zod";
import * as schema from "./schema";

const envSchema = z.object({ DATABASE_URL: z.url() });
const env = envSchema.parse(process.env);

export const pool = new Pool({ connectionString: env.DATABASE_URL, max: 10 });
export const db = drizzle({ client: pool, schema, casing: "snake_case" });

export type Database = typeof db;
export type Transaction = Parameters<Parameters<Database["transaction"]>[0]>[0];
export type Executor = Database | Transaction;
```

- `schema` is the module with every table **and** relation
  ([relations.md](relations.md) § Registering relations in the client).
- `casing` repeats the value of `drizzle.config.ts`
  ([rules/schema-casing.md](rules/schema-casing.md)).
- The env schema is parsed once at startup and crashes the boot when the
  URL is missing; why and how is the Zod rule
  [../../zod/references/rules/parse-at-boundary.md](../../zod/references/rules/parse-at-boundary.md).
- `drizzle(env.DATABASE_URL)` and `drizzle({ connection: { connectionString, ssl } })`
  also work; they create the pool themselves. Pass `{ client }` when the
  pool needs options or has to be closed (`await pool.end()` on shutdown and
  after tests).

## Typing what receives the client

| Parameter | Type | Accepts |
| --- | --- | --- |
| a function that never runs inside a transaction | `Database` | `db` |
| a function a transaction also calls | `Executor` | `db` and the `tx` of `db.transaction` |

A `tx` is not a `Database`: passing it where `Database` is expected fails
the type check with `Property '$client' is missing` (checked on 0.45.4).
The function shape itself, `db` first then one input object:
[rules/core-function-shape.md](rules/core-function-shape.md).

```ts
import { eq } from "drizzle-orm";
import { drizzle } from "drizzle-orm/node-postgres";
import { integer, pgTable, text } from "drizzle-orm/pg-core";

const users = pgTable("users", { id: integer().primaryKey(), name: text().notNull() });
const db = drizzle(process.env.DATABASE_URL!, { schema: { users } });
type Database = typeof db;
type Transaction = Parameters<Parameters<Database["transaction"]>[0]>[0];
type Executor = Database | Transaction;

export type RenameUserInput = { userId: number; name: string };

export async function renameUser(db: Executor, { userId, name }: RenameUserInput) {
  return db.update(users).set({ name }).where(eq(users.id, userId)).returning();
}

await db.transaction(async (tx) => {
  await renameUser(tx, { userId: 1, name: "Ada" });
});
```

## Options of drizzle()

| Option | Does |
| --- | --- |
| `schema` | enables `db.query.<table>`; 1.x uses `relations` instead |
| `casing: "snake_case"` | maps camelCase keys to snake_case columns in every query (0.x) |
| `logger: true` | prints every statement |
| `logger: { logQuery(query, params) {} }` | receives every statement; how tests count them is in [testing.md](testing.md) § Counting statements |

## Errors from the database

A failed statement rejects with `DrizzleQueryError` (exported from
`"drizzle-orm"`): its `message` is `Failed query: <sql>` plus the params, and the driver's
error, with the PostgreSQL `code`, is its `cause` (checked on 0.45.4 with
PGlite). Branch on `cause.code`, never on the message. Which codes a write
maps to which response is `drizzle-mutation`'s.
