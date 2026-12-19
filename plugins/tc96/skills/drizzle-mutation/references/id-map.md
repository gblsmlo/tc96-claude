---
description: Where the body of each DRZ-* ID of drizzle-mutation lives, generated from the rule files and the notes.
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
| `DRZ-QUERY-04` | Drizzle - Writes and Transactions | 4. Update and delete |
| `DRZ-QUERY-05` | Drizzle - Writes and Transactions | 4. Update and delete |
| `DRZ-QUERY-06` | Drizzle - Writes and Transactions | 2. Upsert — `onConflictDoNothing` and `onConflictDoUpdate` |
| `DRZ-QUERY-07` | Drizzle - Writes and Transactions | 1. Insert |
| `DRZ-TX-01` | Drizzle - Writes and Transactions | 5. Transactions |
| `DRZ-TX-02` | Drizzle - Writes and Transactions | 5. Transactions |
| `DRZ-TX-03` | Drizzle - Writes and Transactions | 5. Transactions |
| `DRZ-TX-04` | Drizzle - Writes and Transactions | 5. Transactions |
| `DRZ-TX-05` | Drizzle - Writes and Transactions | 5. Transactions |
