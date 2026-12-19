---
title: Drizzle ORM
kind: guide
description: Entry point for Drizzle ORM on PostgreSQL, with the mental model, the version the notes document, the routing to the satellite notes and to the guide that defines each rule family.
version: 1.0.0
origin: tc96-claude
local-changes: []
aliases: []
docs:
  - https://orm.drizzle.team/docs/overview
  - https://orm.drizzle.team/docs/get-started-postgresql
tags:
  - typescript
  - backend
  - database
  - orm
  - postgresql
  - reference
  - agent-context
verified-at: 2026-10-24
---
# Guided reference: fundamentals

The entry point for Drizzle ORM on PostgreSQL: the mental model, a router to the satellite notes and rules citable by ID. It covers the fundamentals (schema, query builder, relations, transactions, migrations, the Zod boundary), not every dialect or driver. When these notes diverge from the official documentation the documentation wins, with the caveat of § 0.

See [Sources consulted](#sources-consulted) and, before anything else, [Verification notes](#verification-notes).

---

## 0. Which version these docs document

The notes in this folder document the `0.x` line. How a project's line is read from its dependencies, and why the live site shows `1.x`: [Drizzle core](drizzle-core.md) § DRZ-CORE-01.

### What changes on 1.x

Source: [Upgrade to v1](https://orm.drizzle.team/docs/upgrade-v1) and [v0 to v1 changes](https://orm.drizzle.team/docs/v0-v1-changes).

| Area | 0.x | 1.x |
| --- | --- | --- |
| Relations | `relations(table, ({ one, many }) => ...)` from `drizzle-orm`, `fields` and `references` | `defineRelations(schema, (r) => ...)` with `r.one.<table>({ from, to })` and `r.many.<table>()` |
| Client | `drizzle(url, { schema })` | `drizzle(url, { relations })` |
| RQB filter | `where: (t, { eq }) => ...` callback | `where: { id: 1 }` object; an explicit `undefined` in a filter field throws |
| Casing | `casing` in `drizzle()` and in `drizzle.config.ts` | `snakeCase.table(...)` and `camelCase.table(...)` from `drizzle-orm/pg-core` |
| Zod | `drizzle-zod` package | `drizzle-orm/zod`; `drizzle-zod` still works and gets no updates |
| Migration folder | `drizzle/0000_*.sql` and `drizzle/meta/_journal.json` | one folder per migration with `migration.sql` and `snapshot.json`; `drizzle-kit check` and `--force` for data-loss prompts |
| Query errors | `DrizzleQueryError` carries the parameters | parameters omitted unless `paramsInErrors: true` |

Both packages are ES modules only on 1.x, with Node.js `^20.19.0 || >=22.12.0`.

---

## 1. How to use these docs

### For a person

Read § 2 once. Use § 5 to find the satellite for the question at hand. § 4 is the index.

### For a coding agent

| Step | Load | When |
| --- | --- | --- |
| 1 | [Drizzle core](drizzle-core.md) § DRZ-CORE-01 — the version check | always, before writing or judging code |
| 2 | the one satellite § 5 points to | the question decides it, not the file being edited |
| 3 | § 6 of this note | only to find where a `DRZ-*` ID's body lives |

**Context economy rule:** never open two satellites by default. Each satellite carries its own decision tree, rules and antipatterns, so the task at hand needs exactly one of them.

---

## 2. Mental model

Four statements.

**1. Drizzle is not a data framework — it is a thin layer over SQL.** The docs say it literally: *"if you know SQL, you know Drizzle"*. It introduces no query language of its own (like Prisma's `where: { AND: [...] }`) — what you write is a composition of functions that generate SQL, and the result is predictable because it is **almost SQL with types**. That is the opposite of Prisma: there you learn Prisma's API on top of SQL; here, SQL knowledge transfers directly.

**2. There are two read APIs, and they solve different problems.** (From here on, **RQB** = Relational Queries — the acronym the `DRZ-RQB-*` IDs use.) The *query builder* (`db.select().from(...)`) is explicit SQL — full control, one `JOIN` at a time, visible in the generated query. *Relational Queries* (`db.query.table.findMany({ with: {...} })`) solve the common case of fetching an entity with its nested relations, **always in a single SQL query** — even when the result looks like N tables nested as JSON. The docs call this the central property for serverless databases, where every round trip costs network latency.

**3. The TypeScript schema is the source of truth — and migration files are a choice, not an obligation.** `drizzle-kit generate` compares the declared schema against the migration history and writes SQL; `drizzle-kit push` applies the difference directly, with no file. They are two legitimate flows for different moments of a project, not a right one and a wrong one. See [Drizzle migrations](drizzle-migrations.md) § DRZ-MIG-04.

**4. Nothing happens that is not in the generated SQL.** No lazy loading, no hidden N+1, no query fired by reading a property. A relation is only fetched when it is in `with`; a `JOIN` only exists when it was written; a write only touches the rows its `where` names — and with no `where`, that is every row. The price of this predictability is that **you** decide the shape of the query — the tool does not decide for you.

---

## 3. Package boundaries

Each driver has its own `drizzle-orm/<driver>` import (`node-postgres`, `postgres-js`, `bun-sql`, `pglite`); see [Get started with PostgreSQL](https://orm.drizzle.team/docs/get-started-postgresql). Which `drizzle-orm`, `drizzle-kit` and `drizzle-zod` versions a project has: [Drizzle core](drizzle-core.md) § DRZ-CORE-01.

---

## 4. API map

| Area | Covers | Satellite |
| --- | --- | --- |
| Connection | `drizzle(url)`, `drizzle({ connection })`, `drizzle({ client })` | [Drizzle ORM](drizzle-orm.md) § 8 |
| Schema declaration | `pgTable`, column types, modifiers, indexes, enums, multi-schema | [Drizzle schema](drizzle-schema.md) |
| Migration | `drizzle-kit generate`/`migrate`/`push`/`pull`, `drizzle.config.ts`, `migrate()` at runtime | [Drizzle migrations](drizzle-migrations.md) |
| Reads | `select`, `where`, joins, aggregation, subquery, CTE, pagination | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) |
| Relations | `relations()`, `one`/`many`, many-to-many, `relationName`, wiring into the client | [Drizzle relations](drizzle-relations.md) |
| Relational Queries | `db.query.table.findMany`/`findFirst`, `with`, `columns`, `where` callback, `extras`, prepared statements | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) |
| Writes | `insert`, `returning`, upsert, insert-from-select, `update`, `delete` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) |
| Transactions | `db.transaction`, `tx.rollback()`, savepoints, isolation | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) |
| Boundary validation | `drizzle-zod`, request and response schemas, coercion | [Drizzle - Zod](drizzle-zod.md) |

---

## 5. Which satellite answers the question

Each decision tree lives in the satellite that owns its context, next to the rules it leads to.

| The question | Satellite and section |
| --- | --- |
| query builder or Relational Queries? one query or several? how do I paginate? | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) § 0 |
| plain insert or upsert? does this need a transaction? how do I clear a field? | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 0 |
| how do I migrate: generate + migrate, or push? | [Drizzle migrations](drizzle-migrations.md) § DRZ-MIG-04 |
| I need to validate data entering or leaving the database — where, and with which schema? | [Drizzle - Zod](drizzle-zod.md) § 0 |
| how do I declare a table, a column, an index, a foreign key? | [Drizzle schema](drizzle-schema.md) |

---

## 6. Where each rule family is defined

This note defines no rule. Each `DRZ-*` family is defined once, in the guide below; the ID to section table is in [README.md](README.md).

| Prefix | Guide |
| --- | --- |
| `DRZ-CORE-*` | [Drizzle core](drizzle-core.md) |
| `DRZ-SCHEMA-*` | [Drizzle schema](drizzle-schema.md) |
| `DRZ-REL-*` | [Drizzle relations](drizzle-relations.md) |
| `DRZ-MIG-*` | [Drizzle migrations](drizzle-migrations.md) |
| `DRZ-QUERY-01`–`03`, `DRZ-RQB-*` | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) |
| `DRZ-QUERY-04`–`07`, `DRZ-TX-*` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) |
| `DRZ-ZOD-*` | [Drizzle - Zod](drizzle-zod.md) |

---

## 7. Skill contract

```
FIRST:    drizzle-core.md § DRZ-CORE-01 (which version)

reads             → Drizzle - Reads and Relations.md (no skill)
writes            → Drizzle - Writes and Transactions.md (no skill)
Zod from a table  → Drizzle - Zod.md (no skill)
a finding         → the one satellite it touches, by the ID table of README.md

WHEN DECLARING A TABLE or RUNNING drizzle-kit:
          the drizzle-schema skill: drizzle-schema.md, drizzle-relations.md, drizzle-migrations.md

AVOID:    a link to orm.drizzle.team before confirming that the
          project is not on @rc/@beta (DRZ-CORE-01)
          two satellites loaded "just in case" (§ 1)
```

### Invariants the skills enforce

1. Check the version before generating code: `DRZ-CORE-01`. The project's `package.json` decides which relations API and which Zod import apply, not the live docs.
2. The source wins, with the caveat of § 0. A divergence between these docs and the **stable** docs is a bug in these docs. A divergence between these docs and the **live** docs may just be v1 announcing itself early.
3. `push`: `DRZ-MIG-01`, `DRZ-MIG-04`.
4. A write without `where`: `DRZ-QUERY-04`.
5. A table's shape in Zod: `DRZ-ZOD-01`.
6. The shape of a data-access function: `DRZ-CORE-03`.
7. A command against a remote database: `DRZ-MIG-08`.

---

## 8. Connecting to the database

The client is built once per process (`DRZ-CORE-04`) with one of three forms: `drizzle(url)`, `drizzle({ connection })` or `drizzle({ client })` ([Get started with PostgreSQL](https://orm.drizzle.team/docs/get-started-postgresql)). Passing the relations to it: `DRZ-REL-05`.

### The test database

A test gets a fresh in-memory PostgreSQL from PGlite ([Drizzle with PGlite](https://orm.drizzle.team/docs/connect-pglite)). The schema comes from the project's migration folder, so the migrations are exercised too ([migrate()](https://orm.drizzle.team/docs/migrations)):

```ts
import { PGlite } from '@electric-sql/pglite'
import { drizzle } from 'drizzle-orm/pglite'
import { migrate } from 'drizzle-orm/pglite/migrator'
import * as schema from './schema'

export async function createTestDb() {
  const statements: string[] = []
  const db = drizzle(new PGlite(), {
    schema,
    logger: { logQuery: (query) => void statements.push(query) },
  })
  await migrate(db, { migrationsFolder: './drizzle' })
  statements.length = 0
  return { db, statements }
}
```

- Statement count: the `logger` option receives every statement sent to the database ([Logging](https://orm.drizzle.team/docs/goodies#logging)). A test runs the code, then reads `statements.length`; clear the array after `migrate()`.
- A relational query (`db.query.<table>.findMany({ with })`) is one statement.
- PGlite runs one connection, so a race between two connections cannot be reproduced on it. A guarantee that depends on one (a double submit, a lost update) is proved with the guarded `where` or the unique constraint it relies on, and the missing race test is named in the report.


---

## 9. Bridges to the stack

| Scenario | Use |
| --- | --- |
| Connection on the Bun runtime | `drizzle-orm/node-postgres`, `drizzle-orm/postgres-js` and the native `drizzle-orm/bun-sql` work under Bun — the runtime side is in `Bun - Dados e Persistência` |
| Hono/Elysia backend | `db` instantiated once and imported by the handlers — the singleton pattern |
| Route input validation | a schema narrowed from `createInsertSchema` feeding the route validator — [Drizzle - Zod](drizzle-zod.md) § 5; the route side is in `Elysia - Schema e Eden` and `Hono - Validação e RPC` |
| A heavier alternative | `Prisma` — a larger abstraction layer, more opinionated migration, without the "explicit SQL" philosophy |
| A thinner alternative | `Knex.js` — a query builder with no types generated from the schema and no RQB |

**Why Drizzle instead of Prisma in this stack:** `Bun - Dados e Persistência` records the criterion — "migration and type generation are what you buy with an ORM", and Drizzle delivers that "while still letting you write SQL", which matches the SQL-first philosophy of the house: less abstraction of its own, more explicit control.

---

## 10. The shape of a data-access function

The shape of a data-access function: `DRZ-CORE-03`. A function that also runs inside a transaction takes a type both `db` and `tx` satisfy: `PgDatabase<PgQueryResultHKT, typeof schema>` ([Transactions](https://orm.drizzle.team/docs/transactions)); a project names it once, as `Executor`, next to the client.

---

## Related

- the `drizzle-schema` skill: declaring tables, relations, `drizzle-kit` migrations
- [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) — select, relations, RQB
- [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) — insert, upsert, update, delete, transactions
- [Drizzle - Zod](drizzle-zod.md) — schemas for the route boundary
- `PostgreSQL` · `Bun - Dados e Persistência` · `Prisma` · `Knex.js` — other tc96 notes, cited by name

## Sources consulted

Verified on **2026-08-16**, versions re-checked on **2026-10-24**:

- the Overview and Get Started PostgreSQL pages of the official documentation — **live content already on the v1-rc line**, see § 0
- `npm view drizzle-orm dist-tags`, `npm view drizzle-kit dist-tags`, `npm view drizzle-zod dist-tags` — published stable versions (2026-10-24: 0.45.4 / 0.31.11 / 0.8.3; `rc` at 1.0.0-rc.5)
- `drizzle-orm@0.45.2/relations.d.ts` — confirms that the stable export is `relations()`, not `defineRelations`
- the `drizzle-orm@1.0.0-rc.5` tarball — ships `zod.js`/`zod.d.ts`, the native replacement for `drizzle-zod`
- Snapshot of the `drizzle-team/drizzle-orm-docs` repository, commit `3e7fe1b3` (2026-03-21, closest to the `0.45.2` tag of 2026-03-27): `overview.mdx`, `get-started-postgresql.mdx`, `sql-schema-declaration.mdx`, `relations.mdx`, `rqb.mdx`, `select.mdx`, `insert.mdx`, `update.mdx`, `delete.mdx`, `transactions.mdx`, `migrations.mdx`, `kit-overview.mdx`, `zod.mdx`, `relations-v1-v2.mdx`
- A playground project (`drizzle-orm@0.45.4`, `drizzle-kit@0.31.11`, `drizzle-zod@0.8.3`, `zod@4.6.7`, PGlite 0.3.16, Bun 1.4.3) where every claim marked *verified* was executed

## Verification notes

- **Which line the live docs, `relations.d.ts` and the `drizzle-zod` deprecation describe:** [Drizzle core](drizzle-core.md) § DRZ-CORE-01 and § 0 of this note.
- **Two claims of the previous Portuguese notes were wrong, and are corrected in the satellites:** `tx.rollback()` does not end the transaction quietly — the awaited `db.transaction()` rejects with `TransactionRollbackError`; and an inner transaction (savepoint) only spares the outer one when its rejection is caught. See [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 5.
- **Not verified in this round:** the MySQL, SQLite, SingleStore, MSSQL and CockroachDB dialects; managed drivers (Neon, Supabase, PlanetScale, Xata, Vercel Postgres); `drizzle-kit studio`/`check`/`up` in detail; `drizzle-seed`. Out of the agreed fundamentals scope.
