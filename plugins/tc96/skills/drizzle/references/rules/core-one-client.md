---
id: DRZ-CORE-04
title: Create the client once per process and import it
since: "0.34"
docs:
  - https://orm.drizzle.team/docs/connect-overview
  - https://orm.drizzle.team/docs/get-started-postgresql
---

# Create the client once per process and import it

`drizzle({ client: pool })` and `drizzle(url)` sit on a connection pool.
A client built inside a request handler opens a new pool per request:
connections pile up until PostgreSQL refuses new ones (`max_connections`,
100 by default), and each request pays the connection handshake. One module
creates the client at module scope; every caller imports it.

## Bad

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

## Good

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

## Notes

- The Bad request also parses its query string by hand; that is a Zod
  boundary concern (`../../../zod/references/rules/parse-at-boundary.md`).
- Serverless runtimes keep module scope between warm invocations, so the
  same rule holds; size `max` to the database's limit divided by the
  number of instances, or put a pooler in front.
- Close the pool on shutdown and after tests: `await pool.end()`.
- Tests build their own client per test through a factory: `testing.md § The test database`.
- Not reproduced here: exhausting a real server's connections needs a
  server; the limit is PostgreSQL's documented default.
