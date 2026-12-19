---
name: drizzle
description: Sets up Drizzle ORM on PostgreSQL (tables, relations, drizzle-kit migrations, the client, PGlite tests) on 0.x or 1.x, with rules checked on drizzle-orm 0.45.4. Not for queries (drizzle-query), writes (drizzle-mutation) or reviews.
tags:
  - skill
  - drizzle
  - database
  - postgresql
rules:
  - DRZ-ZOD
---

# drizzle

Declare or change the PostgreSQL schema of one task (tables, columns,
indexes, constraints, enums, relations), wire the client and the test
database, and turn the change into a reviewed `drizzle-kit` migration, in
the API line the project is on; apply the rule each situation needs, prove
it with the project's type check, tests and a clean `generate`, and report
with the rule IDs. This skill holds what every `drizzle-*` skill shares.

## References

Read the section a step names, whole, when the step is reached. Each rule
file in `references/rules/` has a front matter `since:`, the first
drizzle-orm version where its Good form compiles as written, and `docs:`,
the official pages behind it.

| File | Holds | Read at |
| --- | --- | --- |
| [project.md](references/project.md) | which Drizzle line a project is on, the project's checks, the report, what needs the person's yes | step 1 (§§ 1-2), steps 4-5 (§ 4), step 6 (§ 2), § Report (§ 3) |
| `references/rules/` | one rule per file: reason, Bad, Good, notes; the index is step 3 | step 3 |
| [schema.md](references/schema.md) | tables, column types, modifiers, keys, indexes, constraints, enums, PostgreSQL schemas, inferred types, file layout | step 4 |
| [relations.md](references/relations.md) | `relations()` on 0.x, `defineRelations()` on 1.x, registering them in the client | step 4, for a relation |
| [connection.md](references/connection.md) | drivers, the client module, `Database`/`Transaction`/`Executor` types, `drizzle()` options, `DrizzleQueryError` | step 4, for the client or a function signature |
| [migrations.md](references/migrations.md) | `drizzle.config.ts`, each `drizzle-kit` command, which workflow, `migrate()`, what `generate` gets wrong, checking the folder | step 5; step 6 |
| [testing.md](references/testing.md) | the PGlite test database, counting statements, testing migrations, what PGlite cannot prove | step 6 |
| [v1.md](references/v1.md) | what differs on the 1.x line, and the move from 0.x | step 1 when the line is 1.x; entry "Move to 1.x" |
| `scripts/drizzle_version.py` | the check of project.md § 1 | step 1 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `relations()` create a foreign key?") | Find the rule in step 3 and answer from it with its ID; a question about an API answers from the reference of the area. Write nothing. |
| A read, a listing, pagination, an N+1, an RQB filter | `drizzle-query`. |
| An insert, update, delete, upsert or transaction | `drizzle-mutation`. |
| Zod schemas generated from a table, a request or response body | `drizzle-zod`; Zod's own rules are in `zod`. |
| A verdict on existing persistence code, a PR or a migration folder | `drizzle-review`. |
| Drizzle is not installed, or the task needs another version | Stop and ask as project.md § 4 says. |
| A migration must be applied, or `push` run, against a database that is not a throwaway | Write the files, then ask as project.md § 4 says. |
| `drizzle-kit generate` needs a rename answer | Ask the person to run it in a terminal, as project.md § 4 says. |
| The dialect is not PostgreSQL | Say the rules are checked on PostgreSQL, as project.md § 1 says, and confirm each API in that dialect's docs. |
| `python3` is missing or older than 3.8 | Decide by hand, as the last row of project.md § 1's "Then" table says. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

Enter at the step the request needs; every entry starts with step 1.

| Request | Run |
| --- | --- |
| Add or change a table, a column, an index, a constraint or an enum | steps 1 to 6, then § Report |
| Declare relations, or fix "`with` throws" / "`db.query.x` is undefined" | steps 1 to 4 and 6 (step 5 only when a foreign key was added), then § Report |
| Set up Drizzle from zero | the install question of project.md § 4; step 1; connection.md § The client module; migrations.md § Config; steps 2 to 6; § Report |
| Generate, fix or apply migrations; choose push or migrate | steps 1, 5 and 6, then § Report |
| Set up the test database | step 1; testing.md § The test database; step 6; § Report |
| Move a project from 0.x to 1.x | step 1; v1.md § Moving a project from 0.x to 1.x; step 6; § Report |

1. **Read the project.** Do [project.md](references/project.md) §§ 1-2 on
   every file the task touches and write down the line of each project. On
   `line 1.x`, read [v1.md](references/v1.md) before any other reference.
2. **Find what the change touches.** Name each file: the schema module (the
   `schema` path of `drizzle.config.ts`), the relations, the client module
   (the file that calls `drizzle(`), the test factory, the `out` folder of
   migrations, and the workflow each environment uses (project.md § 2,
   last rows).
3. **Pick the rules.** Read every rule whose row matches the code; the first
   column is what the code does or needs.

   | The code | Rule |
   | --- | --- |
   | is written in a project, or from docs, of a line not yet checked | [DRZ-CORE-01](references/rules/core-version-line.md) |
   | declares a table, an enum or a `pgSchema` | [DRZ-CORE-02](references/rules/core-export-tables.md) |
   | is a function that reads or writes through the client | [DRZ-CORE-03](references/rules/core-function-shape.md) |
   | creates the client or a pool | [DRZ-CORE-04](references/rules/core-one-client.md) |
   | has a column that references its own table | [DRZ-SCHEMA-02](references/rules/schema-self-reference.md) |
   | repeats columns across tables (timestamps, soft delete, tenant) | [DRZ-SCHEMA-03](references/rules/schema-reusable-columns.md) |
   | gives a column a default | [DRZ-SCHEMA-04](references/rules/schema-default-vs-runtime.md) |
   | declares a generated primary key | [DRZ-SCHEMA-05](references/rules/schema-identity-columns.md) |
   | needs a TypeScript type for a row | [DRZ-SCHEMA-06](references/rules/schema-inferred-types.md) |
   | maps camelCase keys to snake_case columns | [DRZ-SCHEMA-07](references/rules/schema-casing.md) |
   | adds a foreign key | [DRZ-SCHEMA-08](references/rules/schema-index-foreign-keys.md), [DRZ-REL-06](references/rules/rel-foreign-key-too.md) |
   | declares a relation | [DRZ-REL-01](references/rules/rel-both-sides.md), [DRZ-REL-02](references/rules/rel-fields-on-fk-side.md), [DRZ-REL-06](references/rules/rel-foreign-key-too.md) |
   | links two tables many-to-many | [DRZ-REL-03](references/rules/rel-junction-table.md) |
   | links two tables by two foreign keys | [DRZ-REL-04](references/rules/rel-relation-name.md) |
   | creates the client that relational queries use | [DRZ-REL-05](references/rules/rel-register-in-client.md) |
   | runs `drizzle-kit push` | [DRZ-MIG-01](references/rules/mig-push-local-only.md), [DRZ-MIG-04](references/rules/mig-one-workflow.md) |
   | changes a database other people or users depend on | [DRZ-MIG-02](references/rules/mig-generate-migrate.md) |
   | deploys where no release step can run the CLI | [DRZ-MIG-03](references/rules/mig-migrate-at-boot.md) |
   | adds, removes or renames a `pgEnum` value | [DRZ-MIG-05](references/rules/mig-enum-changes.md) |
   | needs SQL that `generate` does not write, or touches an existing migration | [DRZ-MIG-06](references/rules/mig-never-edit-applied.md) |
   | runs `drizzle-kit generate` | [DRZ-MIG-07](references/rules/mig-review-generated-sql.md) |

4. **Write the change.** Write the Good form of each rule from step 3. Take
   a name, an option or a type from schema.md, relations.md or
   connection.md, never from memory or from the live docs, which show 1.x.
   On 1.x, v1.md decides how each section is written. In a project on a
   drizzle-orm older than a rule's `since:`, use the rule's Notes for an
   older form; when there is none, ask to upgrade as project.md § 4 says.
   A Zod schema in this code (env, `jsonb`) follows the `zod` skill's rules.
5. **Make the migration.** Pick the workflow with
   migrations.md § Which workflow, run `drizzle-kit generate --name <what changed>`
   with the project's package manager, and read the result as
   [DRZ-MIG-07](references/rules/mig-review-generated-sql.md) says. A drop,
   a rename, an enum value removed, or applying to a database that is not a
   throwaway: ask first (project.md § 4).
6. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Types | the type check command of project.md § 2 | exit 0 |
   | Tests | a test through the project's client factory (testing.md § The test database): for a relation, a `with` query returning the nested row; for a constraint, the write it refuses; run with the test command of project.md § 2 | exit 0; and with the change reverted once, the test for it fails; then restore it |
   | Schema and migrations agree | `drizzle-kit generate` after step 5's file is in place | it prints `No schema changes, nothing to migrate` |
   | Migrations apply from zero | the test of testing.md § Testing migrations | it passes, and the second `migrate()` applies nothing |

   A check that cannot run goes into the report as `not run`, with why.

## Report

As [project.md](references/project.md) § 3 says.

## Related skills

| Situation | Skill |
| --- | --- |
| Reads, relational queries, pagination, N+1 | `drizzle-query` |
| Inserts, updates, deletes, upserts, transactions, constraint errors | `drizzle-mutation` |
| Zod schemas from a table for a request or a response | `drizzle-zod` |
| A verdict on existing persistence code or a migration folder | `drizzle-review` |
| A Zod schema of its own (env vars, a `jsonb` shape) | `zod` |
| The `bun test` setup, mocks and CI command around the test database | `bun-test-build` |
| Loading env vars and other Bun runtime APIs | `bun-runtime` |
