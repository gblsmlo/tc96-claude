---
name: drizzle-schema
description: Declares or changes a Drizzle ORM PostgreSQL schema (tables, columns, indexes, enums, relations), wires the client and makes a reviewed drizzle-kit migration. Not for reads, writes, Zod or reviews (no skill).
tags:
  - skill
  - drizzle
  - database
  - postgresql
rules:
  - DRZ-CORE@^1
  - DRZ-SCHEMA@^1
  - DRZ-REL@^1
  - DRZ-MIG@^1
---

# drizzle-schema

Declare or change the PostgreSQL schema of one task with Drizzle ORM on the 0.x or 1.x line the project uses: tables, columns, indexes, constraints, enums, relations and the client. Turn the change into a reviewed `drizzle-kit` migration, prove it, and report with the rule IDs.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Drizzle guides](../../docs/drizzle/README.md) | the ID table: each `DRZ-*` ID with its guide and section | step 1 |
| [Drizzle core](../../docs/drizzle/drizzle-core.md) | `DRZ-CORE`: reading the line, exports, the client | steps 1 and 3 |
| [Drizzle schema](../../docs/drizzle/drizzle-schema.md) | `DRZ-SCHEMA`: columns, keys, defaults, casing, indexes | step 2 |
| [Drizzle relations](../../docs/drizzle/drizzle-relations.md) | `DRZ-REL`: declaring and registering relations | step 2, for a relation |
| [Drizzle migrations](../../docs/drizzle/drizzle-migrations.md) | `DRZ-MIG`: workflow, enums, reading a migration | steps 4 and 5 |
| [Drizzle ORM](../../docs/drizzle/drizzle-orm.md) | § 0 what changes on 1.x; § 8 the test database | step 1 on 1.x; step 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin guides are the fallback | step 1 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `relations()` create a foreign key?") | Answer from the rule section with its ID. Write nothing. |
| A read, a listing, an N+1 | No skill: rules in `docs/drizzle/drizzle-reads-and-relations.md` (`DRZ-QUERY`, `DRZ-RQB`). |
| An insert, update, delete, upsert or transaction | No skill: rules in `docs/drizzle/drizzle-writes-and-transactions.md` (`DRZ-QUERY-04` to `-07`, `DRZ-TX`). |
| Zod schemas from a table | No skill: rules in `docs/drizzle/drizzle-zod.md` (`DRZ-ZOD`). A body schema: `zod-write`. |
| A verdict on existing persistence, a PR or a migration folder | No skill: the guides of the ID table in `docs/drizzle/README.md`. |
| Drizzle is not installed, or the task needs a version other than the project's | Ask the person for the yes of the first row below, with the package and version, then continue. |
| The project is on 1.x | Write the 1.x forms of [Drizzle ORM](../../docs/drizzle/drizzle-orm.md) § 0 and Relations v2 (see Links); the guides' examples and the `_journal.json` folder layout are 0.x. |
| The dialect is not PostgreSQL | Say the rules were checked on PostgreSQL and stop. |
| A migration is meant for a database that is not local | Write and prove the files, then give the person the exact command (`DRZ-MIG-08`); the hook `block-remote-db.py` catches a URL written in the command. |
| `generate` asks whether a column was renamed | Ask the person to run it in a terminal and answer the prompt. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Needs the person's yes

Ask once, with the exact change and what it affects, and wait.

| Change | Why it asks |
| --- | --- |
| Install, add or upgrade `drizzle-orm`, `drizzle-kit` or a driver | changes dependencies |
| A drop, a rename, a `serial` to identity move, a removed enum value (`DRZ-MIG-05`) | loses data or rewrites rows |
| Setting or changing `casing` on a database that exists (`DRZ-SCHEMA-07`) | renames every column |
| `migrate` or `push` on a database that is not a throwaway one | changes shared data |

## Steps

1. **Read the rules and the project.** Read the guides of `rules:` from the project, the plugin guides when it has none. Then collect, from `package.json`, `drizzle.config.ts` and the code:

   | Fact | How |
   | --- | --- |
   | The line | `grep -m1 '"version"' node_modules/drizzle-orm/package.json node_modules/drizzle-kit/package.json`; no `node_modules`: [DRZ-CORE-01](../../docs/drizzle/drizzle-core.md) says where else to read it |
   | The files | the schema module, the client module, `out`, `casing`, the migration folder |
   | The commands | type check, scoped tests and the `drizzle-kit` scripts, from `AGENTS.md` or `package.json` |
   | The databases | the URL each script and `.env` points to, and which are throwaway (`DRZ-MIG-01`), local or shared, and whether each uses `push` or migrations (`DRZ-MIG-04`); ask the person when `AGENTS.md` does not say |
   | The project's docs | `version:` and `local-changes` in the project's `docs/stack/drizzle/` guides, when they exist |

2. **Pick the rules.** Read each rule section the change touches, whole, and apply it:

   | The change | Rules |
   | --- | --- |
   | A new table or column | `DRZ-SCHEMA-03`, `DRZ-SCHEMA-04`, `DRZ-SCHEMA-05`, `DRZ-SCHEMA-06`, `DRZ-CORE-02` |
   | A foreign key or a relation | `DRZ-REL-01` to `DRZ-REL-06`, `DRZ-SCHEMA-08` |
   | A table that references itself | `DRZ-SCHEMA-02` |
   | An enum, adding or changing values | `DRZ-MIG-05` |
   | `casing` | `DRZ-SCHEMA-07` |
   | An index or a unique constraint on a non-key column | `DRZ-SCHEMA-08` and the Drizzle schema guide |

3. **Write the schema and the client.** Edit the schema module, then the relations. A project with no client, config or scripts gets them now, after the install yes (ask which driver and which line, 0.x or 1.x): the client once per process (`DRZ-CORE-04`) with the tables and relations (`DRZ-REL-05`), `drizzle.config.ts` with `dialect: 'postgresql'`, and separate `db:generate` and `db:migrate` scripts (`DRZ-MIG-07`).

4. **Generate the migration.** Pick the workflow by database (`DRZ-MIG-01`, `DRZ-MIG-02`, `DRZ-MIG-04`). `generate` diffs the schema against the migration folder and needs no database, but check that the script's URL, in `.env` too, is not remote (`DRZ-MIG-08`). On migrations, run the project's generate script, then read the new files with the table of `DRZ-MIG-07`; fix the schema and generate again for a wrong result. A database on `push` gets no migration file; a migration an applied database already has is not edited, a new one is added (`DRZ-MIG-06`): say so in the report (`DRZ-MIG-01`). A relation-only change writes none either.

5. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Types | the project's type check | exit 0 |
   | Tests | the project's scoped tests on a test database built by `migrate()` from the migration folder ([Drizzle ORM](../../docs/drizzle/drizzle-orm.md) § 8) | exit 0 |
   | No drift | the project's generate script, run again after the migration is in place; delete any file it writes | it reports no schema changes |
   | Reading | the four rows of the `DRZ-MIG-07` table | each passes |

   A check the project cannot run (no test database, no local database) goes under `Not run` in the report.

6. **Apply, or hand over.** Apply on a local throwaway database. A local database that is not throwaway needs the yes above; a remote one is the person's command (`DRZ-MIG-08`).

## Report

```text
Drizzle: line <0.x|1.x>, drizzle-orm <version>, drizzle-kit <version>
Changed: <each file, with the rule IDs written in full>
Migration: <file, what it creates, drops or rewrites; or none and why>
Checks: <check, command, result>
Not run: <check, why>
Needs the person: <the command for a remote database, a yes still pending>
Divergence: <a project guide on another major version or with local-changes, and what was followed>
Open: <questions the task does not settle>
```

## Links

- [Relations v2](https://orm.drizzle.team/docs/relations-v2)
