---
description: The antipatterns drizzle-review meets most, each with its canonical DRZ-* ID and the rule file or note that decides.
---

# Antipatterns a review meets most

`DRZ-SCHEMA-01` is an alias of `DRZ-CORE-02` and never appears in a review. Rows without an ID cite the section, never an invented `DRZ-*`. The full grids are the build skills' `references/antipatterns.md`; the third column is a rule file of `drizzle` or a note section ("Reads", "Writes", "Drizzle-Zod") of this skill's `docs:`.

| Antipattern | Canonical ID | Rule file or note |
| --- | --- | --- |
| `drizzle({ schema })` without the `relations` — `with` throws at runtime | `DRZ-REL-05` | [rel-register-in-client.md](../../drizzle/references/rules/rel-register-in-client.md) |
| A relation declared on one side only | `DRZ-REL-01` | [rel-both-sides.md](../../drizzle/references/rules/rel-both-sides.md) |
| Two relations between the same tables without `relationName` | `DRZ-REL-04` | [rel-relation-name.md](../../drizzle/references/rules/rel-relation-name.md) |
| One query per item inside `map`/`for` | `DRZ-RQB-01` | Reads note § 0.2 |
| `offset` inside a nested `with` | `DRZ-RQB-02` | Reads note § 3.4 |
| `eq`/`and` imported inside an RQB `where` | `DRZ-RQB-03` | Reads note § 3.3 |
| `extras` without `.as()`, or with v1 per-field callbacks | `DRZ-RQB-04` / no ID | Reads note § 3.5 |
| A user value in `sql.raw` | `DRZ-QUERY-02` | Reads note § 1.7 |
| `sql` as the default filtering route | `DRZ-QUERY-03` | Reads note § 1.7 |
| `select` without a projection where the subset matters | `DRZ-QUERY-01` | Reads note § 1.1 |
| `update`/`delete` without `where`, or with a filter that can collapse | `DRZ-QUERY-04` | Writes note § 4.2 |
| `undefined` used to clear a field | `DRZ-QUERY-05` | Writes note § 4.1 |
| `select` followed by a conditional `insert` instead of an upsert | `DRZ-QUERY-06` | Writes note § 2 |
| `values(list)` with no guard for an empty list | `DRZ-QUERY-07` | Writes note § 1 |
| Atomic writes outside a shared transaction | `DRZ-TX-01` | Writes note § 5 |
| The outer `db` used inside the transaction block | `DRZ-TX-03` | Writes note § 5 |
| `tx.rollback()` with no `TransactionRollbackError` handling; an uncaught savepoint | `DRZ-TX-04` | Writes note § 5.1 |
| Read a value, check in JavaScript, unguarded write | `DRZ-TX-05` | Writes note § 4.3 |
| Matching a constraint violation on `error.message` | no ID | Writes note § 4.4 |
| Hand-written Zod duplicating columns | `DRZ-ZOD-01` | Drizzle-Zod note § 0.2 |
| `.extend()` over a generated column | `DRZ-ZOD-02` | Drizzle-Zod note § 4 |
| The table's whole insert schema as the body; a response with the password hash | `DRZ-ZOD-03` | Drizzle-Zod note § 2 |
| A date column parsed from JSON without coercion | `DRZ-ZOD-04` | Drizzle-Zod note § 3 |
| A replacement that drops `null` on a nullable column | `DRZ-ZOD-05` | Drizzle-Zod note § 4.1 |
| An update schema that lets `{}` reach `set()` | `DRZ-ZOD-06` | Drizzle-Zod note § 6 |
| A `jsonb().$type<T>()` written without a schema | `DRZ-ZOD-07` | Drizzle-Zod note § 4.3 |
| `push` in staging or production | `DRZ-MIG-02` | [mig-generate-migrate.md](../../drizzle/references/rules/mig-generate-migrate.md) |
| `push` and `generate` coexisting in the same environment | `DRZ-MIG-04` | [mig-one-workflow.md](../../drizzle/references/rules/mig-one-workflow.md) |
| An enum value changed without a migration | `DRZ-MIG-05` | [mig-enum-changes.md](../../drizzle/references/rules/mig-enum-changes.md) |
| `.default` confused with `.$default` | `DRZ-SCHEMA-04` | [schema-default-vs-runtime.md](../../drizzle/references/rules/schema-default-vs-runtime.md) |
| Self-referencing FK without `AnyPgColumn` | `DRZ-SCHEMA-02` | [schema-self-reference.md](../../drizzle/references/rules/schema-self-reference.md) |
| A migration edited by hand after it was applied, or without its snapshot | `DRZ-MIG-06` | [mig-never-edit-applied.md](../../drizzle/references/rules/mig-never-edit-applied.md) |
| A foreign key column that queries filter or join on, with no index | `DRZ-SCHEMA-08` | [schema-index-foreign-keys.md](../../drizzle/references/rules/schema-index-foreign-keys.md) |
| An index that is a strict prefix of another | no ID | [schema.md](../../drizzle/references/schema.md) § Keys, indexes and constraints |
| A listing without `limit` on an open-volume screen | no ID | Reads note § 0.3 |
| `updated_at` kept by discipline, with neither `$onUpdate` nor a trigger | no ID | [schema.md](../../drizzle/references/schema.md) § Modifiers |
| Several positional inputs after `db` — two ids of the same type can swap | `DRZ-CORE-03` | [core-function-shape.md](../../drizzle/references/rules/core-function-shape.md) |
