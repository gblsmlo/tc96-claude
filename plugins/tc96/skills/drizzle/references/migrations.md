---
description: Generating, reading and applying migrations with drizzle-kit, and checking the migration folder.
docs:
  - https://orm.drizzle.team/docs/migrations
  - https://orm.drizzle.team/docs/kit-overview
  - https://orm.drizzle.team/docs/drizzle-config-file
  - https://orm.drizzle.team/docs/drizzle-kit-generate
  - https://orm.drizzle.team/docs/drizzle-kit-migrate
  - https://orm.drizzle.team/docs/drizzle-kit-push
  - https://orm.drizzle.team/docs/kit-custom-migrations
---

# Migrations with drizzle-kit

Scope: how the TypeScript schema becomes SQL in a database with
`drizzle-kit` 0.31.x (0.x line), which workflow fits which environment, and
what each command writes. What changes on 1.x: [v1.md](v1.md) § drizzle-kit.

## Config

```ts
import { defineConfig } from "drizzle-kit";

export default defineConfig({
  dialect: "postgresql",
  schema: "./src/db/schema.ts",
  out: "./drizzle",
  dbCredentials: { url: process.env.DATABASE_URL! },
  casing: "snake_case",
});
```

| Option | Default | Note |
| --- | --- | --- |
| `dialect` | none, required | `"postgresql"` |
| `schema` | none, required | a file, a folder or a glob; every export in it is read |
| `out` | `"./drizzle"` | where `generate` writes and `migrate` reads |
| `dbCredentials` | none | `url`, or `host`/`port`/`user`/`password`/`database`/`ssl`; needed by `migrate`, `push`, `pull`, `studio` |
| `casing` | none | 0.x only; must match the client ([rules/schema-casing.md](rules/schema-casing.md)) |
| `migrations` | `{ table: "__drizzle_migrations", schema: "drizzle" }` | where applied migrations are recorded |
| `schemaFilter`, `tablesFilter` | `public`, all tables | what `push` and `pull` manage |
| `strict` | `false` | `push` asks before every statement |
| `breakpoints` | `true` | `--> statement-breakpoint` between statements |

`drizzle.config.ts` runs in Node or Bun, not in the app: it reads
`process.env` as loaded by the shell or a `dotenv` import at its top.

## Commands

| Command | Does | Writes or changes |
| --- | --- | --- |
| `drizzle-kit generate [--name <n>]` | diffs the schema against the last snapshot | `drizzle/0001_<n>.sql`, `drizzle/meta/0001_snapshot.json`, an entry in `drizzle/meta/_journal.json` |
| `drizzle-kit generate --custom --name <n>` | writes an empty migration for hand-written SQL (data moves, extensions, triggers) | the same three files, the `.sql` empty |
| `drizzle-kit migrate` | applies every journal entry not yet in `drizzle.__drizzle_migrations` | the database |
| `drizzle-kit push` | diffs the schema against the live database and applies it | the database only; no file |
| `drizzle-kit pull` | introspects a database | a TypeScript schema and relations under `out` |
| `drizzle-kit check` | checks the migration folder for consistency | nothing |
| `drizzle-kit studio` | a local data browser | nothing |

Run them through the project's package manager (`bunx drizzle-kit ...`,
`npx drizzle-kit ...`) or its `package.json` scripts.

## Which workflow

The first yes wins.

| Question | Workflow | Rule |
| --- | --- | --- |
| Does the database belong to staging, production, or more than one person? | `generate`, review the SQL, commit it, then `migrate` in CI or the deploy | [rules/mig-generate-migrate.md](rules/mig-generate-migrate.md) |
| Does the app deploy where no step can run a CLI (serverless, a single container)? | `generate`, then `migrate()` at boot | [rules/mig-migrate-at-boot.md](rules/mig-migrate-at-boot.md) |
| Is it a throwaway local or test database? | `push` is allowed | [rules/mig-push-local-only.md](rules/mig-push-local-only.md) |

One database never takes both `push` and `migrate`
([rules/mig-one-workflow.md](rules/mig-one-workflow.md)).

## Applying at runtime

```ts
import { drizzle } from "drizzle-orm/node-postgres";
import { migrate } from "drizzle-orm/node-postgres/migrator";

const db = drizzle(process.env.DATABASE_URL!);
await migrate(db, { migrationsFolder: "./drizzle" });
```

Each driver has its migrator: `drizzle-orm/postgres-js/migrator`,
`drizzle-orm/pglite/migrator`, `drizzle-orm/bun-sql/migrator`. A second run
applies nothing: entries already recorded in `drizzle.__drizzle_migrations`
are skipped (checked on PGlite). The `migrationsFolder` path is read at
runtime, so the deploy must ship the `drizzle/` folder with the app.

## What generate gets wrong unless you look

| Situation | What happens | Do |
| --- | --- | --- |
| a column or table renamed in the schema | `generate` asks "rename or create?" in an interactive prompt. In a shell without a terminal (CI, an agent's shell) it prints `Interactive prompts require a TTY terminal`, writes no file and still exits 0 | Ask the person to run it in a terminal (project.md § 4); then check that a new file exists |
| a column dropped, or a rename answered as create | `ALTER TABLE ... DROP COLUMN`; the data is gone | needs the yes of project.md § 4; move the data first in a `--custom` migration |
| an enum value added | `ALTER TYPE ... ADD VALUE` | safe |
| an enum value removed | the column goes through `text`, the type is recreated; rows holding the removed value make it fail | [rules/mig-enum-changes.md](rules/mig-enum-changes.md) |
| a `NOT NULL` column with no default added to a table with rows | the migration fails on apply | add a default, or add it nullable, backfill, then set `NOT NULL` |
| a table or enum not exported | it is left out of the SQL | [rules/core-export-tables.md](rules/core-export-tables.md) |

Every generated file is read before it is applied
([rules/mig-review-generated-sql.md](rules/mig-review-generated-sql.md)).
A generated file already applied anywhere is never edited
([rules/mig-never-edit-applied.md](rules/mig-never-edit-applied.md)).

## Checking the migration folder

| Check | How | Passes when |
| --- | --- | --- |
| The schema and the migrations agree | `drizzle-kit generate` on a clean working tree | it prints `No schema changes, nothing to migrate` and writes no file |
| The chain is intact | `drizzle/meta/_journal.json` entries, `drizzle/meta/*_snapshot.json` and `drizzle/*.sql` | the same count, and each journal `tag` has its `.sql` file |
| The migrations apply from zero | `migrate()` on a fresh PGlite database ([testing.md](testing.md) § Testing migrations) | no error, and a second run applies nothing |
