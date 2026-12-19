---
description: Where the body of each DRZ-* ID of drizzle-query lives, generated from the rule files and the notes.
generated-by: skills/drizzle-review/scripts/generate-id-map.sh
generated-at: 2026-12-17
---

# ID map

An index of the ID families this skill cites (`drizzle-review` carries the full map), not a copy: open the file in the second column, at the section in the third, only when a finding needs the rule's body. An ID in `drizzle/references/rules/` is owned by the foundation skill `drizzle`; any other row names a note listed in `docs:` of the skill.
Regenerate with `bash skills/drizzle-review/scripts/generate-id-map.sh`.

| ID | Body in | Section |
| --- | --- | --- |
| `DRZ-CORE-01` | [core-version-line.md](../../drizzle/references/rules/core-version-line.md) | Write the API of the line the project is on |
| `DRZ-CORE-02` | [core-export-tables.md](../../drizzle/references/rules/core-export-tables.md) | Export every table, enum and PostgreSQL schema from the schema module |
| `DRZ-CORE-03` | [core-function-shape.md](../../drizzle/references/rules/core-function-shape.md) | Take the database first, then one typed input object |
| `DRZ-CORE-04` | [core-one-client.md](../../drizzle/references/rules/core-one-client.md) | Create the client once per process and import it |
| `DRZ-QUERY-01` | Drizzle - Reads and Relations | 1. Query builder: `select` |
| `DRZ-QUERY-02` | Drizzle - Reads and Relations | 1. Query builder: `select` |
| `DRZ-QUERY-03` | Drizzle - Reads and Relations | 1. Query builder: `select` |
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
