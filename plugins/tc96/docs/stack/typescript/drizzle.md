---
title: Drizzle
kind: guide
description: "What Drizzle ORM is, what it owns in a project, where to look up its API (official docs) and the DRZ-* rules: the project's decisions and the traps the docs do not prevent. Read before writing a table, a migration, a query, a transaction or a schema generated from a table."
version: 2.0.0
origin: tc96-claude
local-changes: []
defines: [DRZ-CORE, DRZ-SCHEMA, DRZ-REL, DRZ-MIG, DRZ-QUERY, DRZ-TX, DRZ-ZOD]
rules: [SCH]
aliases:
  - drizzle-orm
  - drizzle-kit
  - drizzle-zod
docs: https://orm.drizzle.team/docs/overview
mcp: none
---

# Drizzle

## Contents

1. Definition
2. Responsibility
3. Version line
4. Where to look up the API
5. What this guide keeps
6. Rules: setup (`DRZ-CORE-*`, `DRZ-SCHEMA-*`, `DRZ-REL-*`)
7. Rules: migrations (`DRZ-MIG-*`)
8. Rules: reads and writes (`DRZ-QUERY-*`, `DRZ-TX-*`)
9. Rules: schemas from tables (`DRZ-ZOD-*`)
10. Removed rules
11. Sources

## 1. Definition

Drizzle ORM is a TypeScript layer over SQL: tables are declared in TypeScript,
queries are function calls that generate predictable SQL, and row types are
inferred from the tables. It ships as three packages: `drizzle-orm` (schema,
client, queries), `drizzle-kit` (migrations) and `drizzle-zod` (Zod schemas
generated from tables).

## 2. Responsibility

What Drizzle owns in a project:

- The database schema in TypeScript: tables, columns, enums, indexes, foreign
  keys and relations.
- The migrations, written and applied by `drizzle-kit`.
- Every read and write against PostgreSQL, through the data-access functions.
- The row types and the row schemas, generated from the tables.

What Drizzle does not own:

- The boundary contract of a request or a response: the schema-first
  discipline ([Schema First](../../foundations/schema-first.md)). Drizzle
  supplies the generated schema; `SCH-*` decides how it is narrowed.
- The schema language: Zod ([Zod](zod.md)).
- The HTTP route, the runtime and the test runner: Elysia, Bun and `bun test`.

## 3. Version line

The rules of this guide are written for the `0.x` line (`npm i drizzle-orm`).
The `1.x` line changes relations (`defineRelations`), the relational `where`,
casing, the Zod package (`drizzle-orm/zod`) and the migration folder, and the
official site shows `1.x` at the URLs `0.x` projects used. Which line a
project is on comes from its own dependencies (`DRZ-CORE-01`). Differences:
[Upgrade to v1](https://orm.drizzle.team/docs/upgrade-v1).

## 4. Where to look up the API

This guide holds no API reference. In order:

1. The rules below: what the project decided.
2. The official docs: [orm.drizzle.team/docs](https://orm.drizzle.team/docs/overview).
   They show the `1.x` line; for a `0.x` project, the version line of § 3
   applies.

Drizzle has no MCP server of its own configured in this plugin (`mcp: none`).

## 5. What this guide keeps

A rule stays in this guide when it changes what gets written, in one of three
ways. Each rule below carries its kind in brackets.

- **[decision]** The project picks one of several valid options.
- **[trap]** A failure that is silent, or only shows on a shared database or
  under load, and that the docs do not prevent.
- **[hook]** A hook enforces the rule; the text says why it blocks.

Correct use of the library, which the docs already teach and
whose mistakes fail loudly (a compile error, a query that throws at once), is
left to them. The rules removed on that ground are listed in § 10.

## 6. Rules: setup (`DRZ-CORE-*`, `DRZ-SCHEMA-*`, `DRZ-REL-*`)

- **`DRZ-CORE-01`** [trap] Write the API of the Drizzle line (0.x or 1.x) the
  project is on, found from the project's own dependencies, never from the
  live documentation. Why: code for one line does not compile on the other,
  and the live site shows `1.x`.
- **`DRZ-CORE-02`** [trap] Export every table, enum and PostgreSQL schema from
  the schema module that `drizzle-kit` reads. Why: `drizzle-kit` sees only
  exports; an unexported `pgEnum` leaves a column whose type nothing creates,
  and the migration fails when applied.
- **`DRZ-CORE-03`** [decision] A data-access function takes the database as its
  first parameter, and everything else as one typed input object when there
  are two or more inputs, an optional input or two inputs of the same type.
  Why: tests pass a PGlite client and transactions pass `tx`; positional ids of
  the same type swap silently.
- **`DRZ-CORE-04`** [trap] Create the Drizzle client once per process, at
  module scope, and import it; never build it inside a request handler. Why:
  each client is a pool, and one per request exhausts `max_connections` under
  load.
- **`DRZ-SCHEMA-03`** [decision] Declare columns that several tables share
  once, as one object of column builders, and spread it into each table. Why:
  repeated timestamp or tenant columns drift (`withTimezone`, `notNull`,
  `$onUpdate`).
- **`DRZ-SCHEMA-07`** [trap] Set the same `casing` in `drizzle.config.ts` and
  in `drizzle()`. Why: the migration and the queries read casing from
  different places; set in one only, they name columns differently.
- **`DRZ-SCHEMA-08`** [trap] Index the foreign key columns that queries filter
  or join on. Why: PostgreSQL does not index the referencing side, so joins and
  `ON DELETE` checks scan the child table, which only shows with real data.
- **`DRZ-REL-06`** [trap] Back every relation with a foreign key. Why:
  `relations()` writes no SQL; without `.references()` the database accepts
  dangling ids, and a relation typed as always present returns `null`.

## 7. Rules: migrations (`DRZ-MIG-*`)

- **`DRZ-MIG-01`** [decision] Run `drizzle-kit push` only against a throwaway
  database. Why: `push` leaves no file and no history, and drops a removed
  column with its data.
- **`DRZ-MIG-02`** [decision] Change a shared database only through
  `drizzle-kit generate` followed by `migrate`. Why: every change is then in
  git, reviewed, and applied in the same order everywhere.
- **`DRZ-MIG-03`** [decision] Apply migrations with the driver's `migrate()` at
  boot when no release step can run them. Why: otherwise new code runs against
  an old schema.
- **`DRZ-MIG-04`** [decision] Give each database one workflow, `push` or
  migrations, never both. Why: `push` diffs against the database, `generate`
  against the last snapshot, and they disagree (`column already exists`).
- **`DRZ-MIG-05`** [trap] Change the values of a `pgEnum` through a migration
  that moves the rows first. Why: removing or renaming a value recreates the
  type, and a row with the old value fails the cast half-way through.
- **`DRZ-MIG-06`** [trap] Never edit a migration a database has applied; add a
  new one. Why: an applied file never runs again, so databases diverge
  silently and the snapshot no longer matches.
- **`DRZ-MIG-07`** [trap] Read every generated migration before it is applied.
  Why: `generate` writes the diff, not the intent: a rename becomes drop plus
  add, and without a terminal it may write nothing and still exit 0.
- **`DRZ-MIG-08`** [hook] A command that carries the URL of a database that is
  not local (applying migrations, `push`, a seed, `psql`) is never run by the
  agent; the person runs it. Enforced by `hooks/block-remote-db.py`.

## 8. Rules: reads and writes (`DRZ-QUERY-*`, `DRZ-TX-*`)

- **`DRZ-QUERY-02`** [trap] Compose a filter with `eq`, `and`, `or` and `not`
  from `drizzle-orm`, never by string concatenation inside `sql`. Why: a
  concatenated value is SQL injection; the query still runs.
- **`DRZ-QUERY-04`** [trap] An `update` or `delete` without `where` must have
  the missing filter confirmed as intentional. Why: it touches every row and
  succeeds.
- **`DRZ-QUERY-05`** [trap] Clear a field with an explicit `null`. Why: `set`
  ignores `undefined`, and the update reports success.
- **`DRZ-QUERY-06`** [trap] Write an upsert with `onConflictDoNothing` or
  `onConflictDoUpdate`, never a `select` followed by a conditional write. Why:
  two queries race under concurrent requests.
- **`DRZ-QUERY-07`** [trap] Guard the empty case of a batch `insert` built from
  a list. Why: `values([])` throws, and only the empty input reaches it.
- **`DRZ-TX-03`** [trap] Use `tx` for every operation inside a transaction,
  never the outer `db`. Why: `db` runs outside it with no visible error.
- **`DRZ-TX-05`** [trap] A write that depends on a value read earlier (balance,
  stock, status) carries the condition in its own `where` and checks
  `returning()`, or locks the row with `for('update')` first; never a read, a
  check in code and an unguarded write. Why: under `read committed` another
  connection changes the row in between, and PGlite in tests cannot show it.

## 9. Rules: schemas from tables (`DRZ-ZOD-*`)

- **`DRZ-ZOD-01`** [decision] `SCH-04` with drizzle-zod: take the schema of a
  table row from `createInsertSchema`, `createSelectSchema` or
  `createUpdateSchema`, never from a hand-written Zod schema, wherever the
  table can be imported. A contract entry that cannot import the table
  (`SCH-05`) is the exception, with the drift test of `SCH-09`.
- **`DRZ-ZOD-03`** [decision] `SCH-06` and `SCH-07` with drizzle-zod: narrow a
  request schema to the fields the caller may set (`.pick()`, or `.omit()` of
  server-owned columns), and `.omit()` from a response schema the columns the
  caller must not see; never the table's whole schema at the boundary.
- **`DRZ-ZOD-04`** [decision] `SCH-08` with drizzle-zod: coerce a value the
  transport carries as a string through `createSchemaFactory({ coerce })`,
  never by hand before or after parsing.
- **`DRZ-ZOD-05`** [trap] A refinement that replaces a nullable or optional
  column with a plain Zod schema restates `.nullable()`, `.optional()` or
  `.nullish()`; prefer the callback form, which keeps them. Why: a replacement
  drops them without an error.
- **`DRZ-ZOD-06`** [trap] A PATCH body derived from `createUpdateSchema`
  rejects the empty object before it reaches `set()`. Why: `{}` parses.
- **`DRZ-ZOD-07`** [trap] Give a `json` or `jsonb` column typed with
  `$type<T>()` a Zod schema for `T` through the refinement argument wherever
  it is written. Why: the generated schema accepts any JSON.

## 10. Removed rules

Removed in 2.0.0 because the library's own docs teach them and their mistakes
fail loudly (§ 5); the docs answer each one.

- `DRZ-SCHEMA-02` Annotate a self-referencing foreign key with `AnyPgColumn`.
- `DRZ-SCHEMA-04` `.default()` for database values, `.$defaultFn()` for app
  values.
- `DRZ-SCHEMA-05` Identity columns instead of `serial`.
- `DRZ-SCHEMA-06` Row types from `$inferSelect` and `$inferInsert`.
- `DRZ-REL-01` Declare each relation on both tables.
- `DRZ-REL-02` `fields` and `references` on the table that holds the foreign
  key.
- `DRZ-REL-03` Many-to-many through a junction table.
- `DRZ-REL-04` `relationName` when two tables are linked twice.
- `DRZ-REL-05` Pass the tables and the relations to the client.
- `DRZ-QUERY-01` Explicit field selection.
- `DRZ-QUERY-03` `sql` only for what the query builder does not express.
- `DRZ-RQB-01` to `DRZ-RQB-05` Relational queries: `with`, root-only
  `offset`, operators from the callback, `.as()` in `extras`, `.prepare()`.
- `DRZ-TX-01` Atomic writes inside one `db.transaction`.
- `DRZ-TX-02` `tx.rollback()` instead of a bare `throw`.
- `DRZ-TX-04` Handling `TransactionRollbackError` and savepoint failures.
- `DRZ-ZOD-02` Field rules through the second argument of `create*Schema`.

Removed in 1.0.0:

- `DRZ-SCHEMA-01` An alias of `DRZ-CORE-02`.

## 11. Sources

- [Drizzle ORM docs](https://orm.drizzle.team/docs/overview)
- [Upgrade to v1](https://orm.drizzle.team/docs/upgrade-v1)
