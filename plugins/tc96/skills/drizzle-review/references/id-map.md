---
description: Where the body of each DRZ-* ID of drizzle-review lives, generated from the rule files and the notes.
generated-by: skills/drizzle-review/scripts/generate-id-map.sh
generated-at: 2026-12-17
---

# ID map

An index of every ID, not a copy: open the file in the second column, at the section in the third, only when a finding needs the rule's body. An ID in `drizzle/references/rules/` is owned by the foundation skill `drizzle`; any other row names a note listed in `docs:` of the skill. `DRZ-SCHEMA-01` is an alias of `DRZ-CORE-02`.
Regenerate with `bash skills/drizzle-review/scripts/generate-id-map.sh`.

| ID | Body in | Section |
| --- | --- | --- |
| `DRZ-CORE-01` | [core-version-line.md](../../drizzle/references/rules/core-version-line.md) | Write the API of the line the project is on |
| `DRZ-CORE-02` | [core-export-tables.md](../../drizzle/references/rules/core-export-tables.md) | Export every table, enum and PostgreSQL schema from the schema module |
| `DRZ-CORE-03` | [core-function-shape.md](../../drizzle/references/rules/core-function-shape.md) | Take the database first, then one typed input object |
| `DRZ-CORE-04` | [core-one-client.md](../../drizzle/references/rules/core-one-client.md) | Create the client once per process and import it |
| `DRZ-MIG-01` | [mig-push-local-only.md](../../drizzle/references/rules/mig-push-local-only.md) | Run push only against a throwaway database |
| `DRZ-MIG-02` | [mig-generate-migrate.md](../../drizzle/references/rules/mig-generate-migrate.md) | Change shared databases with generate, then migrate |
| `DRZ-MIG-03` | [mig-migrate-at-boot.md](../../drizzle/references/rules/mig-migrate-at-boot.md) | Apply migrations at boot when no release step can run them |
| `DRZ-MIG-04` | [mig-one-workflow.md](../../drizzle/references/rules/mig-one-workflow.md) | Give each database one workflow, push or migrations |
| `DRZ-MIG-05` | [mig-enum-changes.md](../../drizzle/references/rules/mig-enum-changes.md) | Change a pgEnum's values through a migration that moves the rows first |
| `DRZ-MIG-06` | [mig-never-edit-applied.md](../../drizzle/references/rules/mig-never-edit-applied.md) | Never edit a migration a database has applied; add a new one |
| `DRZ-MIG-07` | [mig-review-generated-sql.md](../../drizzle/references/rules/mig-review-generated-sql.md) | Read every generated migration before it is applied |
| `DRZ-QUERY-01` | Drizzle - Reads and Relations | 1. Query builder: `select` |
| `DRZ-QUERY-02` | Drizzle - Reads and Relations | 1. Query builder: `select` |
| `DRZ-QUERY-03` | Drizzle - Reads and Relations | 1. Query builder: `select` |
| `DRZ-QUERY-04` | Drizzle - Writes and Transactions | 4. Update and delete |
| `DRZ-QUERY-05` | Drizzle - Writes and Transactions | 4. Update and delete |
| `DRZ-QUERY-06` | Drizzle - Writes and Transactions | 2. Upsert — `onConflictDoNothing` and `onConflictDoUpdate` |
| `DRZ-QUERY-07` | Drizzle - Writes and Transactions | 1. Insert |
| `DRZ-REL-01` | [rel-both-sides.md](../../drizzle/references/rules/rel-both-sides.md) | Declare each relation on both tables |
| `DRZ-REL-02` | [rel-fields-on-fk-side.md](../../drizzle/references/rules/rel-fields-on-fk-side.md) | Put fields and references on the table that holds the foreign key |
| `DRZ-REL-03` | [rel-junction-table.md](../../drizzle/references/rules/rel-junction-table.md) | Model many-to-many through an explicit junction table |
| `DRZ-REL-04` | [rel-relation-name.md](../../drizzle/references/rules/rel-relation-name.md) | Name each relation when two tables are linked twice |
| `DRZ-REL-05` | [rel-register-in-client.md](../../drizzle/references/rules/rel-register-in-client.md) | Pass the tables and the relations to the client |
| `DRZ-REL-06` | [rel-foreign-key-too.md](../../drizzle/references/rules/rel-foreign-key-too.md) | Back every relation with a foreign key |
| `DRZ-RQB-01` | Drizzle ORM | 6. Normative rules |
| `DRZ-RQB-02` | Drizzle ORM | 6. Normative rules |
| `DRZ-RQB-03` | Drizzle - Reads and Relations | 3. Relational Queries (RQB) |
| `DRZ-RQB-04` | Drizzle - Reads and Relations | 3. Relational Queries (RQB) |
| `DRZ-RQB-05` | Drizzle - Reads and Relations | 3. Relational Queries (RQB) |
| `DRZ-SCHEMA-01` | [core-export-tables.md](../../drizzle/references/rules/core-export-tables.md) | Export every table, enum and PostgreSQL schema from the schema module |
| `DRZ-SCHEMA-02` | [schema-self-reference.md](../../drizzle/references/rules/schema-self-reference.md) | Annotate a self-referencing foreign key with AnyPgColumn |
| `DRZ-SCHEMA-03` | [schema-reusable-columns.md](../../drizzle/references/rules/schema-reusable-columns.md) | Declare shared columns once and spread them |
| `DRZ-SCHEMA-04` | [schema-default-vs-runtime.md](../../drizzle/references/rules/schema-default-vs-runtime.md) | Pick .default() for database values and $defaultFn() for app values |
| `DRZ-SCHEMA-05` | [schema-identity-columns.md](../../drizzle/references/rules/schema-identity-columns.md) | Use identity columns for generated keys, not serial |
| `DRZ-SCHEMA-06` | [schema-inferred-types.md](../../drizzle/references/rules/schema-inferred-types.md) | Read row types from the table, never write them by hand |
| `DRZ-SCHEMA-07` | [schema-casing.md](../../drizzle/references/rules/schema-casing.md) | Set the same casing in drizzle.config.ts and in drizzle() |
| `DRZ-SCHEMA-08` | [schema-index-foreign-keys.md](../../drizzle/references/rules/schema-index-foreign-keys.md) | Index the foreign key columns that queries filter or join on |
| `DRZ-TX-01` | Drizzle - Writes and Transactions | 5. Transactions |
| `DRZ-TX-02` | Drizzle - Writes and Transactions | 5. Transactions |
| `DRZ-TX-03` | Drizzle - Writes and Transactions | 5. Transactions |
| `DRZ-TX-04` | Drizzle - Writes and Transactions | 5. Transactions |
| `DRZ-TX-05` | Drizzle - Writes and Transactions | 5. Transactions |
| `DRZ-ZOD-01` | Drizzle ORM | 6. Normative rules |
| `DRZ-ZOD-02` | Drizzle - Zod | 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-03` | Drizzle - Zod | 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-04` | Drizzle - Zod | 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-05` | Drizzle - Zod | 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-06` | Drizzle - Zod | 8. Rules — `DRZ-ZOD-*` |
| `DRZ-ZOD-07` | Drizzle - Zod | 8. Rules — `DRZ-ZOD-*` |
