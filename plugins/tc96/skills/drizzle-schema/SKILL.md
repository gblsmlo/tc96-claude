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

Change a PostgreSQL schema with Drizzle ORM (0.x, 1.x) through a reviewed `drizzle-kit` migration.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Drizzle guides](../../docs/stack/drizzle/README.md) | § 2: ID to guide | step 2 |
| [Core](../../docs/stack/drizzle/drizzle-core.md), [schema](../../docs/stack/drizzle/drizzle-schema.md), [relations](../../docs/stack/drizzle/drizzle-relations.md) | `DRZ-CORE`, `DRZ-SCHEMA`, `DRZ-REL` | step 1 (`DRZ-CORE-01` only); steps 2, 3 |
| [Drizzle migrations](../../docs/stack/drizzle/drizzle-migrations.md) | `DRZ-MIG` | steps 4, 5 |
| [Drizzle ORM](../../docs/stack/drizzle/drizzle-orm.md) | § 0 (1.x); § 8 (test database) | steps 1, 5 |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only | Answer from the rule section. |
| A read, a write, Zod from a table, a verdict | No skill: Drizzle guides § 2. |
| Drizzle missing or another version | The first yes below. |
| The project is on 1.x | Write the 1.x forms (ORM § 0); guide examples are 0.x. |
| Not PostgreSQL | Say the rules cover PostgreSQL only; stop. |
| A remote database | Write and prove the files; the person runs the command (`DRZ-MIG-08`). |
| `generate` asks about a rename | The person runs it and answers. |

## Needs the person's yes

Ask once.

| Change | Why it asks |
| --- | --- |
| Install or upgrade `drizzle-orm`, `drizzle-kit`, a driver | dependencies |
| A drop, a rename, `serial` to identity, a removed enum value (`DRZ-MIG-05`) | loses data |
| `casing` changed on a live database (`DRZ-SCHEMA-07`) | renames columns |
| `migrate` on a non-throwaway database | shared data |

## Steps

1. **Read the project.** Open only `DRZ-CORE-01` (no `node_modules`) and ORM § 0 (1.x). Collect:

   | Fact | How |
   | --- | --- |
   | The line | `grep -m1 '"version"' node_modules/drizzle-{orm,kit}/package.json`; none: `DRZ-CORE-01` |
   | Files, scripts | schema, client, `out`, `casing`; type check, tests, `drizzle-kit` scripts |
   | Databases | the URL of each script and `.env`: throwaway, local or remote, `push` or migrations (`DRZ-MIG-01`, `-04`); else ask |
   | Rules | `grep -rl "^defines:" docs`; of the matches that list a prefix of `rules:`, read only `version:`, `local-changes`. A difference: follow the project, `Divergence` |

2. **Pick the rules.** Open the section of each ID the change touches:

   | The change | Rules |
   | --- | --- |
   | A new table or column | `DRZ-SCHEMA-03` to `-06`, `DRZ-CORE-02` |
   | A foreign key, relation | `DRZ-REL-01` to `-06`, `DRZ-SCHEMA-08` |
   | A self-referencing table | `DRZ-SCHEMA-02` |
   | An enum | `DRZ-MIG-05` |
   | `casing` | `DRZ-SCHEMA-07` |
   | An index or unique on a non-key column | `DRZ-SCHEMA-08` |

3. **Write** the schema, then relations. No client, config or scripts: add them after the install yes (ask driver and line): `DRZ-CORE-04`, `DRZ-REL-05`, `dialect: 'postgresql'`, scripts `db:generate`, `db:migrate`.

4. **Generate the migration.** `generate` needs no database.

   | Database | Do | IDs |
   | --- | --- | --- |
   | On `push` | no migration file; say so in the report | `DRZ-MIG-01` |
   | On migrations | the generate script; a wrong file: fix, run again; delete the old one only as `DRZ-MIG-06` Notes allow; relation-only: no file | `DRZ-MIG-02`, `-04` |
   | A database applied it (else ask) | add a new one, never edit | `DRZ-MIG-06` |

5. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Types | type check | exit 0 |
   | Tests | scoped tests on a database built by `migrate()` (ORM § 8) | exit 0 |
   | No drift | generate again; delete any file it writes | no changes |
   | Reading | each new migration, by the `DRZ-MIG-07` table | each row passes |

   Cannot run: `Not run`.

6. **Apply** on a local throwaway database only; else the yes above or the remote row.

## Report

```text
Drizzle: line <0.x|1.x>, drizzle-orm <version>, drizzle-kit <version>
Changed: <each file, rule IDs in full>
Migration: <file, what it creates, drops, rewrites; or none and why>
Checks: <check, command, result>
Not run: <check, why>
Needs the person: <remote-database command, pending yes>
Divergence: <project guide on another major or with local-changes; what was followed>
Open: <questions the task does not settle>
```
