---
description: Read antipatterns of drizzle-query, each with its DRZ-* ID, the fix and where the rule body lives.
---

# Read antipatterns


Rows without a `DRZ-*` ID cite the section, never an invented ID. The Body column is a rule file of `drizzle` or a section of a note listed in this skill's `docs:` ("Reads", "Writes", "Hub", "Zod").

| Antipattern | ID | Fix | Body |
| --- | --- | --- | --- |
| A read inside `map`/`for`/`Promise.all`, once per item | `DRZ-RQB-01` | `with`, or one `inArray` query grouped in a `Map` | Reads note § 0.2, § 4 |
| `drizzle(client)` or `{ schema: tables }` without the `relations()` | `DRZ-REL-05` | register tables **and** relations | [rel-register-in-client.md](../../drizzle/references/rules/rel-register-in-client.md) |
| A relation declared on one side only | `DRZ-REL-01` | declare both sides | [rel-both-sides.md](../../drizzle/references/rules/rel-both-sides.md) |
| `fields`/`references` on the `many()` side | `DRZ-REL-02` | they belong on the side with the FK | [rel-fields-on-fk-side.md](../../drizzle/references/rules/rel-fields-on-fk-side.md) |
| `with` straight from users to groups, skipping the junction | `DRZ-REL-03` | go through the junction, flatten after | [rel-junction-table.md](../../drizzle/references/rules/rel-junction-table.md) |
| Two relations to the same table without `relationName` | `DRZ-REL-04` | name both sides alike | [rel-relation-name.md](../../drizzle/references/rules/rel-relation-name.md) |
| `where: eq(posts.id, id)` in `findMany`/`findFirst` | `DRZ-RQB-03` | `where: (posts, { eq }) => eq(posts.id, id)` | Reads note § 3.3 |
| `offset` inside a nested `with` | `DRZ-RQB-02` | `limit` only below the root | Reads note § 3.4 |
| An `extras` entry without `.as()` | `DRZ-RQB-04` | `.as('name')` | Reads note § 3.5 |
| `extras: { x: (t) => sql… }` on 0.x (v1 syntax) | no ID | an aliased value, or one function returning the object | Reads note § 3.5 |
| Another table's Drizzle columns in an `extras` subquery | no ID | name the inner table in plain SQL | Reads note § 3.5 |
| A user value in `sql.raw`, or a filter concatenated into `sql` | `DRZ-QUERY-02` | operators; `sql` interpolation is parameterized | Reads note § 1.7 |
| `sql` as the default filter | `DRZ-QUERY-03` | `eq`/`and`/`ilike`/`inArray`… | Reads note § 1.7 |
| `select()` of every column where a subset matters | `DRZ-QUERY-01` | explicit fields, or `columns` in RQB | Reads note § 1.1 |
| A hot query rebuilt on every call | `DRZ-RQB-05` | `.prepare()` with `sql.placeholder` | Reads note § 3.7 |
| A listing that grows with the data, with no `limit` | no ID | offset or keyset | Reads note § 0.3, § 5 |
| Pagination ordered by a non-unique column | no ID | the primary key as the last sort key | Reads note § 5.1 |
| A `where` inside `with` expected to filter the parent | no ID | `exists` in the root `where`, or a join | Reads note § 2.3 |
| Several positional inputs after `db` (`posts(db, authorId, userId, page)`) | `DRZ-CORE-03` | `db: Database`, then one typed input object | [core-function-shape.md](../../drizzle/references/rules/core-function-shape.md) |
