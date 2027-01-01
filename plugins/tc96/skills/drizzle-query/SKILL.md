---
name: drizzle-query
description: 'Writes, fixes, tests or reviews Drizzle ORM (PostgreSQL) reads and single-statement writes: select with filters and joins, relational queries, raw sql, insert, update, delete, upsert and batch insert, against the DRZ-QUERY-* rules. Use whenever a change, bug or review is about querying or writing rows, even if Drizzle is not named: an update that reports success but changes nothing, a field that never clears, a filter built from a string, an empty list that throws, a delete without a where, an N+1, or "review this query". Not for tables, columns or migrations (drizzle-schema), multi-statement writes, transactions or read-then-write races (drizzle-transaction, DRZ-TX-*), schemas from tables (drizzle-zod) or Zod schemas (zod).'
version: 1.0.1
defines: [DRZ-QUERY]
rules:
  - DRZ-CORE@^2
  - DRZ-MIG@^2
  - DRZ-TX@^1
  - TEST@^1
---

# drizzle-query

Get Drizzle reads and single writes right on PostgreSQL, in one of two modes. The rules are below, the code that applies them is in [examples](references/examples.md); the API comes from [orm.drizzle.team](https://orm.drizzle.team/docs).

| Asked to | Mode | Changes files |
| --- | --- | --- |
| write, fix, test a query or a single write | write | yes |
| review, audit, check | review | no |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| Project on 0.x or 1.x | Write that line's API (`DRZ-CORE-01`, [Drizzle](../../docs/stack/typescript/drizzle.md) § 3); the examples show 0.x. |
| Not PostgreSQL | Stop: the rules are written for it. |
| A command needs a remote database URL | Do not run it (`DRZ-MIG-08`); the person runs it. |
| Several statements that must succeed together, or a write that depends on a value read earlier | Hand over to drizzle-transaction (`DRZ-TX-*`). |
| A table, column or index is missing | Hand over to drizzle-schema. |
| No file in scope imports `drizzle-orm` | Say so; stop. |

## Steps

1. **Project and line.** Read `package.json` for `drizzle-orm` and its version, and the schema module the queries import. A project file with `defines:` for `DRZ-QUERY` (`grep -rlE "^defines:.*DRZ-QUERY" docs`) wins over this skill; say so under `Open`.
2. **Scope.** write: the function and its callers. review: the files named, else the diff (`git diff --name-only <base>...HEAD`), else the package; keep the files that import `drizzle-orm`. review keeps `git status --short` for step 5.
3. **Apply the rules below.** write: open the section of [examples](references/examples.md) for the query (list, relational read, raw `sql`, clear, guarded write, upsert, batch) and follow its shape, with the signature of `DRZ-CORE-03`; a departure goes under `Open`. review compares against the same section and scans for candidates; a hit is confirmed only by its rule line and reason:
   `grep -nE "sql\.raw|[^.]sql[^a-z]|\.(update|delete)\(|\.values\(|onConflict" <files>`
4. **Tests.** Each rule a function states has a test on PGlite built by `migrate()` ([examples](references/examples.md) § 8): the matching case, and the case the rule guards (no row matched, `null`, empty list, other tenant). write adds the missing ones; review reports them.
5. **Prove it.**

   | Mode | Check | Passes when |
   | --- | --- | --- |
   | write | the changed test files and the tests of what was changed, one by one (`bun test ./<path>.test.ts`, or the project's runner), then `scripts.typecheck`, else `bun check` (`TEST-08`) | exit 0 |
   | review | every finding has `file:line`, the quoted line, an ID | none without them |
   | review | `git status --short` now and at step 2 | the same |

   Cannot run: `Not run`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently or only with real data or load), the rule, and why. `DRZ-CORE-03` (the data-access signature) and `DRZ-TX-*` are cited, not owned.

- **`DRZ-QUERY-02`** trap. Compose a filter with `eq`, `and`, `or` and `not` from `drizzle-orm`, never by string concatenation or `sql.raw` of a caller value; a value interpolated in a `sql` template is a bound parameter and is safe. Why: a concatenated value is SQL injection; the query still runs.
- **`DRZ-QUERY-04`** trap. An `update` or `delete` without `where` must have the missing filter confirmed as intentional. Why: it touches every row and succeeds.
- **`DRZ-QUERY-05`** trap. Clear a field with an explicit `null`. Why: `set` ignores `undefined`, and the update reports success.
- **`DRZ-QUERY-06`** trap. Write an upsert with `onConflictDoNothing` or `onConflictDoUpdate`, never a `select` followed by a conditional write. Why: two queries race under concurrent requests.
- **`DRZ-QUERY-07`** trap. Guard the empty case of a batch `insert` built from a list. Why: `values([])` throws, and only the empty input reaches it.

## Report

```text
Drizzle query <write|review>: <scope>: <n> files; drizzle-orm <version> (<0.x|1.x>)
Changed: <file:line> — <what> (<ID>)                     # write
Findings: <file:line> — <ID> — `<line>` — <what breaks>  # review
Pass: <file>                                             # review
Checks: <check> → <result>; Not run: <check, why>
Open: <questions; project rules that differ; hand-overs>
```
