---
titulo: Drizzle ORM
description: Entry point for Drizzle ORM on PostgreSQL, with the mental model, the version the notes document, the routing to the satellite notes and the rules by ID.
defines: [DRZ-RQB, DRZ-ZOD]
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
verificado-em: 2026-10-24
---
# Guided reference: fundamentals

The entry point for Drizzle ORM on PostgreSQL: the mental model, a router to the satellite notes and rules citable by ID. It covers the fundamentals (schema, query builder, relations, transactions, migrations, the Zod boundary), not every dialect or driver. When these notes diverge from the official documentation the documentation wins, with the caveat of § 0.

See [Sources consulted](#sources-consulted) and, before anything else, [Verification notes](#verification-notes).

---

## 0. Which version these docs document

The notes in this folder document the `0.x` line. Which line a project is on, how to check it and why the live site shows `1.x`: `project.md` § 1 Which Drizzle. What changes on `1.x` (relations, RQB filters, the Zod import): `v1.md` § What changes.

---

## 1. How to use these docs

### For a person

Read § 2 once. Use § 5 to find the satellite for the question at hand. § 4 is the index.

### For a coding agent

| Step | Load | When |
| --- | --- | --- |
| 1 | `project.md` § 1 Which Drizzle — the version check | always, before writing or judging code |
| 2 | the one satellite § 5 points to | the question decides it, not the file being edited |
| 3 | § 6 of this note | only to find where a `DRZ-*` ID's body lives |

**Context economy rule:** never open two satellites by default. Each satellite carries its own decision tree, rules and antipatterns, so the task at hand needs exactly one of them.

---

## 2. Mental model

Four statements.

**1. Drizzle is not a data framework — it is a thin layer over SQL.** The docs say it literally: *"if you know SQL, you know Drizzle"*. It introduces no query language of its own (like Prisma's `where: { AND: [...] }`) — what you write is a composition of functions that generate SQL, and the result is predictable because it is **almost SQL with types**. That is the opposite of Prisma: there you learn Prisma's API on top of SQL; here, SQL knowledge transfers directly.

**2. There are two read APIs, and they solve different problems.** (From here on, **RQB** = Relational Queries — the acronym the `DRZ-RQB-*` IDs use.) The *query builder* (`db.select().from(...)`) is explicit SQL — full control, one `JOIN` at a time, visible in the generated query. *Relational Queries* (`db.query.table.findMany({ with: {...} })`) solve the common case of fetching an entity with its nested relations, **always in a single SQL query** — even when the result looks like N tables nested as JSON. The docs call this the central property for serverless databases, where every round trip costs network latency.

**3. The TypeScript schema is the source of truth — and migration files are a choice, not an obligation.** `drizzle-kit generate` compares the declared schema against the migration history and writes SQL; `drizzle-kit push` applies the difference directly, with no file. They are two legitimate flows for different moments of a project, not a right one and a wrong one. See `migrations.md` § Which workflow.

**4. Nothing happens that is not in the generated SQL.** No lazy loading, no hidden N+1, no query fired by reading a property. A relation is only fetched when it is in `with`; a `JOIN` only exists when it was written; a write only touches the rows its `where` names — and with no `where`, that is every row. The price of this predictability is that **you** decide the shape of the query — the tool does not decide for you.

---

## 3. Package boundaries

Driver packages and their `drizzle-orm/<driver>` imports: `connection.md` § Drivers. Which `drizzle-orm`, `drizzle-kit` and `drizzle-zod` versions a project has: `project.md` § 1 Which Drizzle.

---

## 4. API map

| Area | Covers | Satellite |
| --- | --- | --- |
| Connection | `drizzle(url)`, `drizzle({ connection })`, `drizzle({ client })` | `connection.md` |
| Schema declaration | `pgTable`, column types, modifiers, indexes, enums, multi-schema | `schema.md` |
| Migration | `drizzle-kit generate`/`migrate`/`push`/`pull`, `drizzle.config.ts`, `migrate()` at runtime | `migrations.md` |
| Reads | `select`, `where`, joins, aggregation, subquery, CTE, pagination | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) |
| Relations | `relations()`, `one`/`many`, many-to-many, `relationName`, wiring into the client | `relations.md` |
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
| how do I migrate: generate + migrate, or push? | `migrations.md` § Which workflow |
| I need to validate data entering or leaving the database — where, and with which schema? | [Drizzle - Zod](drizzle-zod.md) § 0 |
| how do I declare a table, a column, an index, a foreign key? | `schema.md` § Declaring a table |

---

## 6. Normative rules

Rules citable by ID. `MUST`/`NEVER` are normative.

### `DRZ-CORE-*`, `DRZ-SCHEMA-*`, `DRZ-MIG-*`, `DRZ-REL-*`

Each one is a rule file of the `drizzle` skill, named by the `id` (and `aliases`) in its front matter: `rules/`. `DRZ-SCHEMA-01` is an alias of `DRZ-CORE-02` (`core-export-tables.md`).

### `DRZ-RQB-*` — Relational Queries

| ID | Rule |
| --- | --- |
| `DRZ-RQB-01` | A read that nests more than one related table **MUST** use `db.query.table.findMany`/`findFirst` with `with`, **NEVER** N separate calls — RQB guarantees a single SQL query. |
| `DRZ-RQB-02` | `offset` **MUST** stay at the root level only — it does not exist in a nested `with`. |

### `DRZ-ZOD-*` — validation boundary

| ID | Rule |
| --- | --- |
| `DRZ-ZOD-01` | Validation of a table row **MUST** derive from `createInsertSchema`/`createSelectSchema`/`createUpdateSchema`, **NEVER** a hand-written Zod schema duplicating the columns, wherever the table can be imported. A contract entry that must reach only Zod (a capability's `<c>.contract.ts`, which the browser loads) cannot import the table: it is written by hand, and a drift test in `infra` against the generated schemas takes the place of the derivation ([Schema First](../schema-first/README.md) § 4, `SCH-09`; `schema-write` skill). *Amended 2026-12-18.* |

### Full families in the satellites

| Family | Body in |
| --- | --- |
| `DRZ-CORE-*` · `DRZ-SCHEMA-*` · `DRZ-MIG-*` · `DRZ-REL-*` | `drizzle/references/rules/` |
| `DRZ-QUERY-01`–`03` · `DRZ-RQB-*` (full body) | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) |
| `DRZ-QUERY-04`–`07` · `DRZ-TX-*` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) |
| `DRZ-ZOD-*` (full body) | [Drizzle - Zod](drizzle-zod.md) |

---

## 7. Skill contract

```
ALWAYS:   drizzle/references/project.md § 1 (which version) — NOT OPTIONAL

drizzle-query     → Drizzle - Reads and Relations.md
drizzle-mutation  → Drizzle - Writes and Transactions.md
drizzle-zod       → Drizzle - Zod.md
drizzle-review    → the one satellite the finding touches, by the ID map

WHEN DECLARING A TABLE or RUNNING drizzle-kit:
          the drizzle skill: schema.md, migrations.md

NEVER:    follow a link to orm.drizzle.team without confirming
          first that the project is not on @rc/@beta
          load two satellites "just in case"
```

### Invariants the skills must enforce

1. **Check the version before generating code.** The project's `package.json` decides which relations API and which Zod import apply — not the live docs.
2. **The source wins, with the caveat of § 0.** A divergence between these docs and the **stable** docs is a bug in these docs. A divergence between these docs and the **live** docs may just be v1 announcing itself early.
3. **`push` never in production.** `DRZ-MIG-02` is the rule that saves the most incidents.
4. **A write without `where` is a write to every row.** `DRZ-QUERY-04`.
5. **Do not duplicate a table's shape in Zod by hand** where the table can be imported; a contract entry the browser loads is the exception, kept in step by a drift test. `DRZ-ZOD-01`.
6. **`db` first, then one input object.** `DRZ-CORE-03` — two ids of the same type cannot swap places silently.

---

## 8. Connecting to the database

The three forms of `drizzle()`, the client module and its exported types, the driver differences: `connection.md` § The client module. Passing the relations to the client: `relations.md` § Registering relations in the client. PGlite for tests: `testing.md` § The test database.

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

`db` first, then one typed input object: `rules/core-function-shape.md` (`DRZ-CORE-03`). `Database` or `Executor` for what receives the client: `connection.md` § Typing what receives the client.

---

## Related

- the `drizzle` skill — [schema.md](../../skills/drizzle/references/schema.md) and [migrations.md](../../skills/drizzle/references/migrations.md): declaring tables, `drizzle-kit`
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

- **Which line the live docs, `relations.d.ts` and the `drizzle-zod` deprecation describe:** [project.md](../../skills/drizzle/references/project.md) § 1 Which Drizzle and [v1.md](../../skills/drizzle/references/v1.md) § What changes.
- **Two claims of the previous Portuguese notes were wrong, and are corrected in the satellites:** `tx.rollback()` does not end the transaction quietly — the awaited `db.transaction()` rejects with `TransactionRollbackError`; and an inner transaction (savepoint) only spares the outer one when its rejection is caught. See [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 5.
- **Not verified in this round:** the MySQL, SQLite, SingleStore, MSSQL and CockroachDB dialects; managed drivers (Neon, Supabase, PlanetScale, Xata, Vercel Postgres); `drizzle-kit studio`/`check`/`up` in detail; `drizzle-seed`. Out of the agreed fundamentals scope.

---

## References

- [project.md](../../skills/drizzle/references/project.md)
- [v1.md](../../skills/drizzle/references/v1.md)
- [migrations.md](../../skills/drizzle/references/migrations.md)
- [connection.md](../../skills/drizzle/references/connection.md)
- [schema.md](../../skills/drizzle/references/schema.md)
- [relations.md](../../skills/drizzle/references/relations.md)
- [rules/](../../skills/drizzle/references/rules/)
- [core-export-tables.md](../../skills/drizzle/references/rules/core-export-tables.md)
- [testing.md](../../skills/drizzle/references/testing.md)
- [rules/core-function-shape.md](../../skills/drizzle/references/rules/core-function-shape.md)
