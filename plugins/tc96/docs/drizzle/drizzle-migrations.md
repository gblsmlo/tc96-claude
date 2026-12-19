---
title: Drizzle migrations
kind: guide
description: "The rules for changing a database with drizzle-kit: generate and migrate, push, boot-time migration, enum changes, edits to applied migrations and remote databases."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: DRZ-MIG
aliases: []
---

# Drizzle migrations

Rules `DRZ-MIG-*`. The index of every `DRZ-*` family is [README.md](README.md).

## Contents

1. DRZ-MIG-01 Run push only against a throwaway database
2. DRZ-MIG-02 Change shared databases with generate, then migrate
3. DRZ-MIG-03 Apply migrations at boot when no release step can run them
4. DRZ-MIG-04 Give each database one workflow, push or migrations
5. DRZ-MIG-05 Change a pgEnum's values through a migration that moves the rows first
6. DRZ-MIG-06 Never edit a migration a database has applied; add a new one
7. DRZ-MIG-07 Read every generated migration before it is applied
8. DRZ-MIG-08 Leave every command against a remote database to the person

## DRZ-MIG-01 Run push only against a throwaway database

- **`DRZ-MIG-01`** Run `drizzle-kit push` only against a throwaway database.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/drizzle-kit-push, https://orm.drizzle.team/docs/migrations

`drizzle-kit push` diffs the schema against the live database and applies
the difference with no file and no history. That is the fastest loop while
a schema is still moving on a database nobody else uses. On a database that
matters, nothing records what was applied, nothing can be reviewed, and a
removed column is dropped with its data.

### Bad

```json
{
  "scripts": {
    "db:sync": "drizzle-kit push"
  }
}
```

with `drizzle.config.ts` reading `DATABASE_URL` from an `.env` that points at
the team's shared development or staging database.

### Good

```ts
// test/db.ts: push to an in-process PGlite database that dies with the test
import { PGlite } from "@electric-sql/pglite";
import { pushSchema } from "drizzle-kit/api";
import { drizzle } from "drizzle-orm/pglite";
import * as schema from "./schema";

export async function freshDb() {
  const db = drizzle({ client: new PGlite(), schema });
  const { apply } = await pushSchema(schema, db as never);
  await apply();
  return db;
}
```

### Notes

| Database | `push` |
| --- | --- |
| PGlite in a test, a local container you can drop | yes |
| shared development, staging, preview, production | no: `DRZ-MIG-02` |

- Moving a database that grew by `push` to migrations: `drizzle-kit pull`
  writes the schema, a snapshot and a first migration whose SQL is commented
  out (checked on drizzle-kit 0.31.11), so `migrate` records it without
  re-creating the tables. Later changes go through `generate`. Running it
  against that database needs the person's yes.

## DRZ-MIG-02 Change shared databases with generate, then migrate

- **`DRZ-MIG-02`** Change a shared database only through `drizzle-kit generate` followed by `migrate`.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/migrations, https://orm.drizzle.team/docs/drizzle-kit-generate, https://orm.drizzle.team/docs/drizzle-kit-migrate

Staging, production and any database more than one person uses change only
through migration files: `drizzle-kit generate` writes the SQL, a person
reads it and commits it, and `drizzle-kit migrate` (or `migrate()`) applies
the files not yet recorded in `drizzle.__drizzle_migrations`. Every change
is in git, reviewed, and applied in the same order everywhere.

### Bad

```yaml
# .github/workflows/deploy.yml
- run: bunx drizzle-kit push
  env:
    DATABASE_URL: ${{ secrets.PRODUCTION_DATABASE_URL }}
```

### Good

```bash
# on the developer's machine, after changing the schema
bunx drizzle-kit generate --name add_post_status
git add drizzle/ && git commit -m "feat(db): add post status"
```

```yaml
# .github/workflows/deploy.yml
- run: bunx drizzle-kit migrate
  env:
    DATABASE_URL: ${{ secrets.PRODUCTION_DATABASE_URL }}
```

### Notes

- Read the generated file before committing it: `DRZ-MIG-07`.
- A deploy with no step that can run a CLI applies them at boot: `DRZ-MIG-03`.
- Running `migrate` against a database that is not a throwaway one needs the
  person's yes.

## DRZ-MIG-03 Apply migrations at boot when no release step can run them

- **`DRZ-MIG-03`** Apply migrations with the driver's `migrate()` at boot when no release step can run them.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/migrations

A serverless function or a single container often has no CI step with
database access between build and start. Then the app applies its own
migrations with the driver's `migrate()` before it serves, from the
`drizzle/` folder shipped with it. Relying on someone to run the CLI after
each deploy leaves new code running against an old schema.

### Bad

```ts
// src/server.ts: the deploy ships new code; the migration waits for someone to remember
import { drizzle } from "drizzle-orm/node-postgres";

export const db = drizzle(process.env.DATABASE_URL!);
Bun.serve({ fetch: () => new Response("ok") });
```

### Good

```ts
// src/server.ts
import { drizzle } from "drizzle-orm/node-postgres";
import { migrate } from "drizzle-orm/node-postgres/migrator";

export const db = drizzle(process.env.DATABASE_URL!);
await migrate(db, { migrationsFolder: "./drizzle" });
Bun.serve({ fetch: () => new Response("ok") });
```

### Notes

- `migrate()` skips migrations already recorded, so every boot can call it
  (checked on PGlite: a second run applies nothing).
- The build must copy `drizzle/` next to the app; the path is read at runtime.
- When many instances boot at once, each one calls `migrate()`; that
  concurrency was not reproduced here (PGlite has one connection). Where the
  platform has a release or pre-deploy step, run `drizzle-kit migrate` there
  once instead (`DRZ-MIG-02`).

## DRZ-MIG-04 Give each database one workflow, push or migrations

- **`DRZ-MIG-04`** Give each database one workflow, `push` or migrations, never both.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/migrations, https://orm.drizzle.team/docs/drizzle-kit-push

`push` compares the schema with the live database; `generate` compares it
with the last snapshot in `drizzle/meta`. Used on the same database, they
disagree about the current state: `push` applies a column that a pending
migration then tries to create again (`column already exists`), or a
migration is generated for something the database already has.

### Bad

```json
{
  "scripts": {
    "db:push": "drizzle-kit push",
    "db:generate": "drizzle-kit generate",
    "db:migrate": "drizzle-kit migrate"
  }
}
```

with one `drizzle.config.ts` and one `DATABASE_URL`, so the same database
gets both.

### Good

```json
{
  "scripts": {
    "db:generate": "drizzle-kit generate",
    "db:migrate": "drizzle-kit migrate",
    "db:check": "drizzle-kit check"
  }
}
```

Tests push to PGlite through `pushSchema` (`mig-push-local-only.md`); every
real database takes migrations.

### Notes

- A project still prototyping can use `push` only, then switch for good:
  `DRZ-MIG-01` Notes.
- A database that already took a `push` and now has migrations needs its
  history checked: `drizzle-kit generate` on a clean tree must propose
  nothing (`DRZ-MIG-07`).

## DRZ-MIG-05 Change a pgEnum's values through a migration that moves the rows first

- **`DRZ-MIG-05`** Change the values of a `pgEnum` through a migration that moves the rows first.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/column-types/pg, https://orm.drizzle.team/docs/kit-custom-migrations

A `pgEnum` is a PostgreSQL type, not a TypeScript union. Adding a value is
a safe `ALTER TYPE ... ADD VALUE`. Removing or renaming one makes
`drizzle-kit` recreate the type: the column is cast to `text`, the type is
dropped and created again, and the column is cast back. Any row that still
holds the removed value makes that last cast fail, half-way through the
migration.

### Bad

```ts
import { integer, pgEnum, pgTable } from "drizzle-orm/pg-core";

// was ["draft", "published", "archived"]; "published" removed in the schema only
export const statusEnum = pgEnum("status", ["draft", "archived"]);

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  status: statusEnum().notNull().default("draft"),
});
```

Checked on drizzle-kit 0.31.11 and PGlite: the generated migration fails
with `invalid input value for enum status: "published"` on a table that has
such a row.

### Good

Move the rows in a migration of their own, then change the enum:

```bash
bunx drizzle-kit generate --custom --name move_published_to_archived
```

```sql
-- drizzle/0007_move_published_to_archived.sql
UPDATE "posts" SET "status" = 'archived' WHERE "status" = 'published';
```

```ts
import { integer, pgEnum, pgTable } from "drizzle-orm/pg-core";

export const statusEnum = pgEnum("status", ["draft", "archived"]);

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  status: statusEnum().notNull().default("draft"),
});
```

Then `bunx drizzle-kit generate --name drop_published_status`, read the SQL
(`DRZ-MIG-07`), and apply both in order.

### Notes

| Change | Generated SQL | Safe |
| --- | --- | --- |
| add a value | `ALTER TYPE "public"."status" ADD VALUE 'x'` | yes |
| remove or rename a value | cast to `text`, `DROP TYPE`, `CREATE TYPE`, cast back | only after no row holds it |

- Removing a value loses information: it needs the person's yes.
- A set of values that changes often fits a lookup table with a foreign key
  better than an enum.

## DRZ-MIG-06 Never edit a migration a database has applied; add a new one

- **`DRZ-MIG-06`** Never edit a migration a database has applied; add a new one.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/migrations, https://orm.drizzle.team/docs/kit-custom-migrations

`migrate` records each applied migration and skips it afterwards. An edit
to an applied file never runs where it was applied, so databases diverge
silently: fresh ones get the edited SQL, old ones keep the original. Edits
to the SQL also leave `drizzle/meta/*_snapshot.json` describing the schema
before the edit, so the next `generate` diffs from a state that no longer
exists. Hand-written SQL goes in a migration of its own.

### Bad

```sql
-- drizzle/0003_add_slug.sql, already applied in staging, edited afterwards
ALTER TABLE "posts" ADD COLUMN "slug" text NOT NULL;
CREATE UNIQUE INDEX "posts_slug_idx" ON "posts" ("slug"); -- added by hand later
```

### Good

```bash
bunx drizzle-kit generate --custom --name backfill_post_slugs
```

```sql
-- drizzle/0004_backfill_post_slugs.sql
UPDATE "posts" SET "slug" = lower(regexp_replace("title", '[^a-zA-Z0-9]+', '-', 'g')) WHERE "slug" IS NULL;
```

and an index that belongs to the schema is declared in the schema, then
generated:

```ts
import { integer, pgTable, text, uniqueIndex } from "drizzle-orm/pg-core";

export const posts = pgTable("posts", {
  id: integer().primaryKey().generatedAlwaysAsIdentity(),
  title: text().notNull(),
  slug: text().notNull(),
}, (t) => [uniqueIndex("posts_slug_idx").on(t.slug)]);
```

### Notes

- `--custom` writes an empty `.sql` plus its snapshot and journal entry
  (checked on drizzle-kit 0.31.11).
- A migration that exists only on the current branch and was applied only
  to a throwaway database can be deleted and generated again.
- The sign of an edited or hand-written migration: journal entries,
  snapshots and `.sql` files that do not match one to one
  (`DRZ-MIG-07`).

## DRZ-MIG-07 Read every generated migration before it is applied

- **`DRZ-MIG-07`** Read every generated migration before it is applied.

Since: drizzle-orm 0.34. Docs: https://orm.drizzle.team/docs/drizzle-kit-generate, https://orm.drizzle.team/docs/migrations

`drizzle-kit generate` writes what the diff says, not what was meant. A
rename answered as "create" becomes `DROP COLUMN` plus `ADD COLUMN`; a new
`NOT NULL` column fails on a table with rows; an enum change recreates the
type. In a shell without a terminal, a rename question makes it write
nothing at all while still exiting 0. So generating and applying are two
steps with a reading in between.

### Bad

```json
{
  "scripts": {
    "db:ship": "drizzle-kit generate && drizzle-kit migrate"
  }
}
```

### Good

```json
{
  "scripts": {
    "db:generate": "drizzle-kit generate",
    "db:migrate": "drizzle-kit migrate"
  }
}
```

After `db:generate`, before anything is applied:

| Check | Passes when |
| --- | --- |
| a new file exists | `git status drizzle/` shows a new `.sql`, a new snapshot and a changed `_journal.json`; otherwise read the command's output for the prompt error |
| no data loss | no `DROP TABLE`, `DROP COLUMN`, `DROP TYPE` or `ALTER ... TYPE` the change did not ask for; one that is asked for has the person's yes |
| it applies to existing rows | each `ADD COLUMN ... NOT NULL` has a `DEFAULT`, or the table is empty everywhere |
| it applies from zero | `migrate()` on a fresh PGlite database passes ([Drizzle ORM](drizzle-orm.md) § 8, The test database, with the project's migration folder) |

### Notes

- Checked on drizzle-kit 0.31.11: with a column renamed and stdin not a
  terminal, `generate` prints `Interactive prompts require a TTY terminal`
  and exits 0 without writing a file. The person answers the prompt in a
  terminal.
- Each failure case above has its Bad and Good in the rule of the same name.

## DRZ-MIG-08 Leave every command against a remote database to the person

- **`DRZ-MIG-08`** A command that carries the URL of a database that is not local (applying migrations, `push`, a seed, `psql`) is never run by the agent; the person runs it.

Since: any version. Docs: https://code.claude.com/docs/en/hooks-guide

### Why

Migrations, seeds and `psql` against the local database are routine. The same command with the URL of a remote database can destroy production data, and no permission rule tells the two apart. A `postgres`, `postgresql`, `mysql`, `mariadb`, `mongodb` or `mongodb+srv` URL in the command is checked by its host. Local hosts are loopback addresses (`127.0.0.1`, `::1`), `localhost`, `host.docker.internal`, a name with no dot (a compose service such as `db`) and a name ending in `.localhost`, `.test` or `.local`. Any other host is remote, including a private network address (`10.x`, `192.168.x`).

### Bad

```sh
bunx drizzle-kit migrate   # with DATABASE_URL=postgres://u:p@db.example.com/app in the command
psql postgres://u:p@db.example.com/app -c "select 1"
```

### Good

```sh
bunx drizzle-kit migrate   # with DATABASE_URL=postgres://u@localhost:5432/app in the command
```

The agent hands the remote command to the person, with the exact text to run.

### Notes

- A URL that comes from an `.env` file or from inside a script (`bun run db:migrate`) is not in the command text; the hook cannot see it, so the rule still binds the agent.
- A host written as a shell variable (`postgres://u@$DB_HOST/app`) cannot be judged by the hook and passes it; the rule still binds the agent.
- A local database that is not a throwaway one still needs the person's yes before the agent changes it.

Enforced by: plugins/tc96/hooks/block-remote-db.py
