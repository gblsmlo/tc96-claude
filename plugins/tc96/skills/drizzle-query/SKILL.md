---
name: drizzle-query
description: Writes and fixes Drizzle ORM reads on PostgreSQL (query builder, RQB, N+1, pagination, aggregations) and proves the statement count in a test. Not for writes (drizzle-mutation), schema or relations (drizzle), Zod or reviews.
docs:
  - /drizzle-team/drizzle-orm-docs
  - ../../docs/drizzle/drizzle-reads-and-relations.md
  - ../../docs/drizzle/drizzle-orm.md
tags:
  - skill
  - drizzle
  - database
# Before finishing, run bunx tsc --noEmit and bun test; the result goes into the Delivery block.
rules:
  - DRZ-QUERY
  - DRZ-RQB
hooks:
  Stop:
    - hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/bun-verify.sh" ] && exec "$d/bun-verify.sh"; done; exit 0'''
          timeout: 900
---

# drizzle-query

Write or fix the reads of one task: choose between the query builder and Relational Queries, avoid a query per item and a list with no ceiling, and prove the statement count in a test. The table, the relations, the client and the test database belong to `drizzle`. This skill owns `DRZ-QUERY-01` to `03` and `DRZ-RQB-*`, whose bodies are the "Reads" §§ 0-5 and "Hub" § 6 notes of `docs:`.

## References

Read the section a step names, whole, when the step is reached.

| File | Holds | Read at |
| --- | --- | --- |
| [project.md](../drizzle/references/project.md) | which Drizzle line, the project's checks, the report, what needs the person's yes | step 1 (§ 1), step 4 (§ 2), § Report (§ 3) |
| [relations.md](../drizzle/references/relations.md) | declaring and registering relations | step 2, when `with` throws or a relation is missing |
| [connection.md](../drizzle/references/connection.md) | the `Database` type a read function takes | step 3 |
| [testing.md](../drizzle/references/testing.md) | the PGlite test database and the statement counter | step 4 |
| [v1.md](../drizzle/references/v1.md) | relations and RQB filters on 1.x | step 1, on `line 1.x` |
| [patterns.md](references/patterns.md) | seven read shapes worth copying | step 3 |
| [antipatterns.md](references/antipatterns.md) | the grid with IDs and the file that holds each rule | steps 3 and 4 |
| [id-map.md](references/id-map.md) | where the body of each `DRZ-*` ID this skill cites lives | any finding |
| `scripts/self-check.sh` | the version line and the query-group AST scan | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

Context7 (the library id in `docs:`, topics `select`, `joins`, `rqb`) only for a query-builder or RQB API that neither these files nor the `drizzle` references cover.

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `with` issue one statement?") | Answer from the rule with its ID. Write nothing. |
| Insert, update, delete, upsert, transaction | `drizzle-mutation`. |
| A table, index, foreign key, relation, client or migration | `drizzle`. |
| A Zod schema for the request or the response | `drizzle-zod`. |
| A verdict on persistence that already exists | `drizzle-review`. |
| The route that calls the read | `elysia-build`. |
| Drizzle not installed, or another version needed | Stop and ask as [project.md](../drizzle/references/project.md) § 4 says. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Which line.** Run [project.md](../drizzle/references/project.md) § 1 on the files the task touches. On `line 1.x`, read [v1.md](../drizzle/references/v1.md) first: `relations()` and callback filters are 0.x forms ([DRZ-CORE-01](../drizzle/references/rules/core-version-line.md)).

2. **Three questions before the first line**, in order:

   | Question | Then |
   | --- | --- |
   | How many tables does the result need? | One: `db.select()`. Several, nested: `db.query.<table>.findMany({ with })`, one statement however deep (`DRZ-RQB-01`). A flat join only to control the join itself. Tree § 0.1. |
   | Will this read run once per item? | A read inside `map`, `for` or `Promise.all` is N+1: fold it into `with`, or into one `inArray` query grouped in a `Map` when the data is not a relation (§ 4). Tree § 0.2. |
   | Can the result grow with the data? | It needs a `limit` and a way to the next page: offset for "page N" over quiet data, keyset for feeds and large tables, the primary key last in the sort. Tree § 0.3. |

   Relations are declared and registered as [relations.md](../drizzle/references/relations.md) says ([DRZ-REL-01](../drizzle/references/rules/rel-both-sides.md), [DRZ-REL-05](../drizzle/references/rules/rel-register-in-client.md)); `with` throwing `undefined is not an object (evaluating 'relation.referencedTable')` is that rule, so fix it before touching a query. A many-to-many `with` goes through the junction table ([DRZ-REL-03](../drizzle/references/rules/rel-junction-table.md)). Filtering the parent by the far side is a join or a subquery in the root `where`: a `where` inside `with` filters the children.

3. **Write it.** Start from the closest shape in [patterns.md](references/patterns.md). The function takes the database first and one typed input object ([DRZ-CORE-03](../drizzle/references/rules/core-function-shape.md)). Two traps the patterns avoid:
   - The RQB `where` is a callback, `(posts, { eq }) => eq(posts.id, id)`; the operators come from its second argument (`DRZ-RQB-03`).
   - `offset` exists only at the root of an RQB call; a nested `with` takes `limit` only (`DRZ-RQB-02`).

4. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | Statement count | a test with the counter of [testing.md](../drizzle/references/testing.md) § Counting statements, run for 5 rows and for 50 | the count is the same: 1 for an RQB read, 2 for a page plus an `inArray` batch |
   | Scan | `bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" .` | no `high` finding; each `candidate` read and settled |
   | Types and tests | the commands of [project.md](../drizzle/references/project.md) § 2 | exit 0 |

   The scan flags reads inside loops, a non-callback RQB `where`, a nested `offset`, `extras` without `.as()`, unregistered relations, `sql.raw` with a variable and listings without a `limit`. A race or a query plan cannot be proved here: write `not verified`.

## Report

As [project.md](../drizzle/references/project.md) § 3 says, with one more line before `Checks`: `Statements: <before> -> <after>, from the counting test`. The `Changed` line cites each ID written in full.

## Example

A feed loads 20 posts, then the author and the comment count of each inside `Promise.all`: 41 statements per page. Rewritten as `db.query.posts.findMany({ with: { author: { columns: { id: true, name: true } } }, extras: { commentCount }, limit: 21 })` with a keyset cursor, the page is one statement, the 21st row says whether there is a next page, and a test asserts `statements.length === 1` for 5 posts and for 50. Cites `DRZ-RQB-01`, `DRZ-RQB-04`.
