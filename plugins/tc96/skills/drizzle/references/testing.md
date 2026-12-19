---
description: The PGlite test database, counting statements, testing migrations and what PGlite cannot prove.
docs:
  - https://orm.drizzle.team/docs/connect-pglite
  - https://orm.drizzle.team/docs/drizzle-kit-push
  - https://orm.drizzle.team/docs/migrations
---

# Testing Drizzle code on PGlite

Scope: the test database every `drizzle-*` skill uses, counting the
statements a function issues, testing the migrations themselves, and what
PGlite cannot prove. Checked with drizzle-orm 0.45.4, drizzle-kit 0.31.11
and `@electric-sql/pglite` 0.6.3 under `bun test`. Which cases to write for a
read, a write or a schema is the sibling skill's; this file is the harness.

## The test database

PGlite is PostgreSQL compiled to WebAssembly, running in the test process:
no server, a fresh database per call, gone when the test ends. Add it as a
dev dependency (`@electric-sql/pglite`). Build the client through the same
factory the app uses, so the test exercises the app's `schema` and `casing`:

```ts
// src/db/client.ts — the factory; the app calls it with its own driver's client
import type { PGlite } from "@electric-sql/pglite";
import { drizzle } from "drizzle-orm/pglite";
import * as schema from "./schema";

export function createDb(client: PGlite, onQuery?: (sql: string) => void) {
  return drizzle({ client, schema, logger: onQuery ? { logQuery: (sql) => onQuery(sql) } : false });
}
export type Database = ReturnType<typeof createDb>;
```

```ts
// src/db/test-db.ts
import { PGlite } from "@electric-sql/pglite";
import { pushSchema } from "drizzle-kit/api";
import * as schema from "./schema";
import { createDb } from "./client";

export async function createTestDb() {
  const statements: string[] = [];
  const db = createDb(new PGlite(), (sql) => statements.push(sql));
  const { apply } = await pushSchema(schema, db as never);
  await apply();
  statements.length = 0;
  return { db, statements };
}
```

- `pushSchema` from `drizzle-kit/api` creates the tables from the schema
  module with no migration files. That is `push` on a throwaway database,
  which [rules/mig-push-local-only.md](rules/mig-push-local-only.md) allows.
  It prints `Pulling schema from database...` to the console.
- `pushSchema` does not apply `casing`: with `casing: "snake_case"` the
  tables come out camelCase. Build such a database from the migrations
  instead ([§ Testing migrations](#testing-migrations)).
- The `as never` cast exists because `pushSchema` is typed for the generic
  `PgDatabase`; the call works at runtime.
- On 1.x, `pushSchema` comes from `drizzle-kit/api-postgres` ([v1.md](v1.md) § drizzle-kit).

## Counting statements

The `logger` receives every statement the client sends: one per
`select`/`insert`/`update`/`delete`, one per relational query however deep its
`with`, and none for the `BEGIN`/`COMMIT` of `db.transaction` (checked on
0.45.4). A count that stays the same for 5 rows and for 50 proves a
function does not query per row:

```ts
import { expect, test } from "bun:test";
import { createTestDb } from "./test-db";
import { posts, users } from "./schema";

declare function listPostsWithAuthors(db: Awaited<ReturnType<typeof createTestDb>>["db"]): Promise<unknown[]>;

for (const n of [5, 50]) {
  test(`lists ${n} posts in one statement`, async () => {
    const { db, statements } = await createTestDb();
    const [author] = await db.insert(users).values({ name: "Ada" }).returning();
    await db.insert(posts).values(Array.from({ length: n }, (_, i) => ({ authorId: author.id, title: `p${i}` })));
    statements.length = 0;
    await listPostsWithAuthors(db);
    expect(statements.length).toBe(1);
  });
}
```

## Testing migrations

```ts
import { PGlite } from "@electric-sql/pglite";
import { expect, test } from "bun:test";
import { drizzle } from "drizzle-orm/pglite";
import { migrate } from "drizzle-orm/pglite/migrator";

test("the migrations apply from zero, and twice is a no-op", async () => {
  const client = new PGlite();
  const db = drizzle({ client });
  await migrate(db, { migrationsFolder: "./drizzle" });
  await migrate(db, { migrationsFolder: "./drizzle" });
  const { rows } = await client.query<{ n: number }>("select count(*)::int as n from drizzle.__drizzle_migrations");
  expect(rows[0].n).toBeGreaterThan(0);
});
```

A database built this way carries what `pushSchema` leaves out: `casing`,
`--custom` SQL, data moves. Pair it with `drizzle-kit generate` on a clean
tree proposing nothing ([migrations.md](migrations.md) § Checking the migration folder).

## What PGlite cannot prove

| Claim | Why not | Say in the report |
| --- | --- | --- |
| two requests racing on the same row | one connection: transactions never interleave | "race not reproduced: PGlite is single-connection" |
| the outer `db` used inside `db.transaction` | PGlite waits for the transaction that is waiting for it, and the test hangs until its timeout; a pool would run it outside the transaction instead | the hang is the signal; the rule is `drizzle-mutation`'s |
| a query plan or an index being used | no production data or statistics | "plan not checked" |
| extensions (`postgis`, `pg_trgm`) | most are not built into PGlite | run those tests against a real server |
| driver behaviour (`pg` pool, postgres.js prepared statements) | a different driver | name the driver that was not exercised |

For any of these, a real PostgreSQL (a container in CI) runs the same tests
with `drizzle-orm/node-postgres` in place of the PGlite factory.
