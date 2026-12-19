---
title: Drizzle guides
kind: guide
description: Index of the Drizzle guides of the plugin and of every DRZ-* rule ID, with the guide and section that define it. Read to find where a DRZ rule lives.
version: 1.0.0
origin: tc96-claude
local-changes: []
aliases: []
docs:
  - https://github.com/gblsmlo/tc96-marketplace
---

# Drizzle guides

The guides the `drizzle*` skills cite. Each rule is defined once, in one guide; skills, agents and hooks cite its ID.

## Contents

1. Families
2. IDs
3. Provenance

## 1. Families

| Prefix | Guide |
| --- | --- |
| `DRZ-CORE-*` | [Drizzle core](drizzle-core.md) |
| `DRZ-SCHEMA-*` | [Drizzle schema](drizzle-schema.md) |
| `DRZ-REL-*` | [Drizzle relations](drizzle-relations.md) |
| `DRZ-MIG-*` | [Drizzle migrations](drizzle-migrations.md) |
| `DRZ-QUERY-01`–`03`, `DRZ-RQB-*` | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) |
| `DRZ-QUERY-04`–`07`, `DRZ-TX-*` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) |
| `DRZ-ZOD-*` | [Drizzle - Zod](drizzle-zod.md) |

[Drizzle ORM](drizzle-orm.md) is the entry note: mental model, routing to the guides and bridges to the stack. It defines no rule.

## 2. IDs

The table is kept by hand: change it when a heading of a guide changes.

<!-- id-table:start -->
| ID | Guide § section |
| --- | --- |
| `DRZ-CORE-01` | [Drizzle core](drizzle-core.md) § DRZ-CORE-01 Write the API of the line the project is on |
| `DRZ-CORE-02` | [Drizzle core](drizzle-core.md) § DRZ-CORE-02 Export every table, enum and PostgreSQL schema from the schema module |
| `DRZ-CORE-03` | [Drizzle core](drizzle-core.md) § DRZ-CORE-03 Take the database first, then one typed input object |
| `DRZ-CORE-04` | [Drizzle core](drizzle-core.md) § DRZ-CORE-04 Create the client once per process and import it |
| `DRZ-MIG-01` | [Drizzle migrations](drizzle-migrations.md) § DRZ-MIG-01 Run push only against a throwaway database |
| `DRZ-MIG-02` | [Drizzle migrations](drizzle-migrations.md) § DRZ-MIG-02 Change shared databases with generate, then migrate |
| `DRZ-MIG-03` | [Drizzle migrations](drizzle-migrations.md) § DRZ-MIG-03 Apply migrations at boot when no release step can run them |
| `DRZ-MIG-04` | [Drizzle migrations](drizzle-migrations.md) § DRZ-MIG-04 Give each database one workflow, push or migrations |
| `DRZ-MIG-05` | [Drizzle migrations](drizzle-migrations.md) § DRZ-MIG-05 Change a pgEnum's values through a migration that moves the rows first |
| `DRZ-MIG-06` | [Drizzle migrations](drizzle-migrations.md) § DRZ-MIG-06 Never edit a migration a database has applied; add a new one |
| `DRZ-MIG-07` | [Drizzle migrations](drizzle-migrations.md) § DRZ-MIG-07 Read every generated migration before it is applied |
| `DRZ-MIG-08` | [Drizzle migrations](drizzle-migrations.md) § DRZ-MIG-08 Leave every command against a remote database to the person |
| `DRZ-QUERY-01` | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) § 1.8 Rules — `DRZ-QUERY-*` (reads) |
| `DRZ-QUERY-02` | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) § 1.8 Rules — `DRZ-QUERY-*` (reads) |
| `DRZ-QUERY-03` | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) § 1.8 Rules — `DRZ-QUERY-*` (reads) |
| `DRZ-QUERY-04` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 4.5 Rules — `DRZ-QUERY-*` (update and delete) |
| `DRZ-QUERY-05` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 4.5 Rules — `DRZ-QUERY-*` (update and delete) |
| `DRZ-QUERY-06` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 2.1 Rule — `DRZ-QUERY-*` (upsert) |
| `DRZ-QUERY-07` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 1.1 Rule — `DRZ-QUERY-*` (insert) |
| `DRZ-REL-01` | [Drizzle relations](drizzle-relations.md) § DRZ-REL-01 Declare each relation on both tables |
| `DRZ-REL-02` | [Drizzle relations](drizzle-relations.md) § DRZ-REL-02 Put fields and references on the table that holds the foreign key |
| `DRZ-REL-03` | [Drizzle relations](drizzle-relations.md) § DRZ-REL-03 Model many-to-many through an explicit junction table |
| `DRZ-REL-04` | [Drizzle relations](drizzle-relations.md) § DRZ-REL-04 Name each relation when two tables are linked twice |
| `DRZ-REL-05` | [Drizzle relations](drizzle-relations.md) § DRZ-REL-05 Pass the tables and the relations to the client |
| `DRZ-REL-06` | [Drizzle relations](drizzle-relations.md) § DRZ-REL-06 Back every relation with a foreign key |
| `DRZ-RQB-01` | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) § 3.8 Rules — `DRZ-RQB-*` |
| `DRZ-RQB-02` | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) § 3.8 Rules — `DRZ-RQB-*` |
| `DRZ-RQB-03` | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) § 3.8 Rules — `DRZ-RQB-*` |
| `DRZ-RQB-04` | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) § 3.8 Rules — `DRZ-RQB-*` |
| `DRZ-RQB-05` | [Drizzle - Reads and Relations](drizzle-reads-and-relations.md) § 3.8 Rules — `DRZ-RQB-*` |
| `DRZ-SCHEMA-02` | [Drizzle schema](drizzle-schema.md) § DRZ-SCHEMA-02 Annotate a self-referencing foreign key with AnyPgColumn |
| `DRZ-SCHEMA-03` | [Drizzle schema](drizzle-schema.md) § DRZ-SCHEMA-03 Declare shared columns once and spread them |
| `DRZ-SCHEMA-04` | [Drizzle schema](drizzle-schema.md) § DRZ-SCHEMA-04 Pick .default() for database values and $defaultFn() for app values |
| `DRZ-SCHEMA-05` | [Drizzle schema](drizzle-schema.md) § DRZ-SCHEMA-05 Use identity columns for generated keys, not serial |
| `DRZ-SCHEMA-06` | [Drizzle schema](drizzle-schema.md) § DRZ-SCHEMA-06 Read row types from the table, never write them by hand |
| `DRZ-SCHEMA-07` | [Drizzle schema](drizzle-schema.md) § DRZ-SCHEMA-07 Set the same casing in drizzle.config.ts and in drizzle() |
| `DRZ-SCHEMA-08` | [Drizzle schema](drizzle-schema.md) § DRZ-SCHEMA-08 Index the foreign key columns that queries filter or join on |
| `DRZ-TX-01` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 5.4 Rules — `DRZ-TX-*` |
| `DRZ-TX-02` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 5.4 Rules — `DRZ-TX-*` |
| `DRZ-TX-03` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 5.4 Rules — `DRZ-TX-*` |
| `DRZ-TX-04` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 5.4 Rules — `DRZ-TX-*` |
| `DRZ-TX-05` | [Drizzle - Writes and Transactions](drizzle-writes-and-transactions.md) § 5.4 Rules — `DRZ-TX-*` |
| `DRZ-ZOD-01` | [Drizzle - Zod](drizzle-zod.md) § 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-02` | [Drizzle - Zod](drizzle-zod.md) § 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-03` | [Drizzle - Zod](drizzle-zod.md) § 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-04` | [Drizzle - Zod](drizzle-zod.md) § 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-05` | [Drizzle - Zod](drizzle-zod.md) § 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-06` | [Drizzle - Zod](drizzle-zod.md) § 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-07` | [Drizzle - Zod](drizzle-zod.md) § 8. Rules — `DRZ-ZOD-*` |
<!-- id-table:end -->

## 3. Provenance

- **Origin:** repository `gblsmlo/tc96-marketplace` (link in the frontmatter), compiled plugin `dist/claude-code/plugins/tc96-backend/` (source in its `drizzle` skill folder).
- **Commit:** `50e330eb13c862d23425b9008f79b30d082ac591` (2026-10-27), version 0.16.0.
- **License:** MIT, the license of the origin repository.
- **Changes to the skills:**
  - relative links and `${CLAUDE_PLUGIN_ROOT}/skills/` became paths from the project root (`.claude/...`);
  - the evals of the source (the `drizzle` skill folder's `<skill>/evals/`), which the compiled plugin does not carry, were copied to `.claude/skills/<skill>/evals/` unchanged.
  - The text of the notes, references and scripts did not change.
- **Skills cited that are not in this project:** `http-contract`, `http-diagnose`, `http-review`, `bun-test-build`, `bun-test-review` and `test-review` (tc96-backend and tc96-core families).
