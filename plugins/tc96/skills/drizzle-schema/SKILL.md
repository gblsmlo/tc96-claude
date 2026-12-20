---
name: drizzle-schema
description: 'Declares or changes a Drizzle ORM (PostgreSQL) schema (tables, columns, indexes, enums, foreign keys, relations), wires the config and the client, and makes a reviewed drizzle-kit migration, against the DRZ-CORE, DRZ-SCHEMA, DRZ-REL and DRZ-MIG rules. Use whenever a change, bug or question is about the shape of the database, even if Drizzle is not named: a new table or column, a migration with DROP COLUMN after a rename, an enum value that breaks the cast, a relation that returns null, a join that scans the child table, "column already exists" after a push, a client built per request, or "set up Drizzle". Not for reads and single writes (drizzle-query), transactions (drizzle-transaction), Zod from a table (drizzle-zod) or a verdict on a schema (no skill).'
version: 1.0.0
rules:
  - DRZ-CORE@^2
  - DRZ-SCHEMA@^2
  - DRZ-REL@^2
  - DRZ-MIG@^2
---

# drizzle-schema

Change a PostgreSQL schema with Drizzle ORM (0.x, 1.x) through a reviewed `drizzle-kit` migration.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Drizzle](../../docs/stack/typescript/drizzle.md) | § 3 (1.x); § 4 (official docs); § 6 `DRZ-CORE`, `DRZ-SCHEMA`, `DRZ-REL`; § 7 `DRZ-MIG` | step 1 (§ 3, `DRZ-CORE-01`); steps 2 to 5 |
| [Examples](references/examples.md) | the code each rule asks for: columns, tables, relations, config, client, `Db`, PGlite test, enum value removed, scripts | steps 3 to 5, the section the change touches |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only | Answer from the rule section. |
| A read or single write; a transaction; Zod from a table | `drizzle-query`; `drizzle-transaction`; `drizzle-zod`. |
| A verdict on the schema | No skill. |
| Drizzle missing or another version | The first yes below. |
| The project is on 1.x | Write the 1.x forms (Drizzle § 3, the official docs); the rules are written for 0.x. |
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

1. **Read the project.** Open `DRZ-CORE-01` only when `node_modules` is missing, and Drizzle § 3 only on 1.x. Collect:

   | Fact | How |
   | --- | --- |
   | The line | `grep -m1 '"version"' node_modules/drizzle-{orm,kit}/package.json`; none: `DRZ-CORE-01` |
   | Files, scripts | schema, client, `out`, `casing`; type check, tests, `drizzle-kit` scripts |
   | Databases | the URL of each script and `.env`: throwaway, local or remote, `push` or migrations (`DRZ-MIG-01`, `-04`); else ask |
   | Rules | `grep -rl "^defines:" docs`; of the matches that list a prefix of `rules:`, read only `version:`, `local-changes`. A difference: follow the project, `Divergence` |

2. **Pick the rules.** Read the line of each ID the change touches; the API itself comes from the official docs (Drizzle § 4):

   | The change | Rules |
   | --- | --- |
   | A new table or column | `DRZ-SCHEMA-03`, `DRZ-CORE-02` |
   | A foreign key, relation | `DRZ-REL-06`, `DRZ-SCHEMA-08` |
   | An enum | `DRZ-CORE-02`, `DRZ-MIG-05` |
   | `casing` | `DRZ-SCHEMA-07` |
   | An index or unique on a non-key column | `DRZ-SCHEMA-08` |

3. **Write** the schema, then relations, in the shape of the matching section of Examples; a departure the rules or the project require goes under `Open`. No client, config or scripts: add them after the install yes (ask driver and line): `DRZ-CORE-04`, the relations passed to the client, `dialect: 'postgresql'`, scripts `db:generate`, `db:migrate`.

4. **Generate the migration.** `generate` needs no database.

   | Database | Do | IDs |
   | --- | --- | --- |
   | On `push` | no migration file; say so in the report | `DRZ-MIG-01` |
   | On migrations | the generate script; a wrong file: fix, run again; delete the old one only if no database applied it (`DRZ-MIG-06`); relation-only: no file | `DRZ-MIG-02`, `-04` |
   | A database applied it (else ask) | add a new one, never edit | `DRZ-MIG-06` |

5. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Types | type check | exit 0 |
   | Tests | scoped tests on a PGlite database built by `migrate()` | exit 0 |
   | No drift | generate again; delete any file it writes | no changes |
   | Reading | each new migration, as `DRZ-MIG-07` says | no unintended drop, rewrite or empty file |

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
