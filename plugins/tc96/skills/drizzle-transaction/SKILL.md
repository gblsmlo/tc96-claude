---
name: drizzle-transaction
description: 'Writes, fixes, tests or reviews Drizzle ORM (PostgreSQL) transactions and writes that depend on a value read earlier (balance, stock, status, version, idempotency key), against the DRZ-TX-* rules it holds. Use whenever a change, bug or review is about doing several writes together or a write after a read, even if "transaction" is not said: a double charge, stock that went negative, a race, a lost update, two clicks paying twice, a retry that repeats the effect, half a change saved, "wrap this in a transaction", "SELECT FOR UPDATE", or "review these transactions". Not for single reads and writes, upserts, filters or batches (drizzle-query), tables, columns or migrations (drizzle-schema), schemas from a table (drizzle-zod).'
version: 1.0.1
defines: [DRZ-TX]
rules:
  - DRZ-CORE@^2
  - DF-MONO@^1
  - TEST@^1
---

# drizzle-transaction

Keep a write that depends on an earlier read correct under concurrency, in one of two modes. The rules are below, the code that applies them is in [examples](references/examples.md); the API comes from the [Drizzle docs](https://orm.drizzle.team/docs).

| Asked to | Mode | Changes files |
| --- | --- | --- |
| write, fix, test a transaction or a guarded write | write | yes |
| review, audit, check | review | no |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| Not PostgreSQL | Say the rules cover PostgreSQL only; stop. |
| Project on 0.x or 1.x | Write that line's API (`DRZ-CORE-01`, [Drizzle](../../docs/stack/typescript/drizzle.md) § 3); the examples show 0.x. |
| A single query with no earlier read (filter, upsert, batch) | `drizzle-query`; stop. |
| A new table, column or index (the idempotency table, a `version` column) | `drizzle-schema`; ask before adding it. |
| Drizzle missing, or another line needed | Ask before installing. |
| No file in scope uses Drizzle | Say so; stop. |
| The write has no id or condition to guard (a count, a balance kept as a sum) | Ask which column carries the state; do not guess. |

## Steps

1. **Read the project and the line.** Collect the Drizzle line (`grep -m1 '"version"' node_modules/drizzle-orm/package.json`, else the lockfile; `DRZ-CORE-01`), the `Db` type and the test database helper, and the isolation level in use. A project file with `defines:` for a `DRZ-TX` prefix (`grep -rlE "^defines:.*DRZ-TX" docs`) wins over this skill; say so under `Open`.
2. **Scope.** write: the use-case, the data-access functions it calls and their tests. review: the files named, else the diff (`git diff --name-only <base>...HEAD`), else the package; keep the files with `.transaction(`, `.for(`, or an `update` after a `select`. review keeps `git status --short` for step 5.
3. **Apply the rules below.** write: open the section of [examples](references/examples.md) for the case (`tx` passed, guarded write, lock, refusal, idempotency key) and follow its shape; a departure the rules or the project require goes under `Open`. review compares against the same section, and also scans for candidates; a hit is confirmed only by its rule line and reason:
   `grep -nE "\.transaction\(|\.for\(|db\.(select|update|insert)|\.returning\(|idempotency|rollback" <files>`
4. **Tests.** Each guarded write has a test where the guard refuses (a status or tenant that does not match) and the row stays as it was; each transaction has a test where a later step fails and the earlier one is gone; an idempotency key has a test with the same key twice. PGlite runs one connection: it cannot show a race, only that the guard refuses a stale value and that a failure rolls back. Say so in the test file and under `Open`; the concurrent test (`DF-MONO-04`) belongs to a real PostgreSQL pool.
5. **Prove it.**

   | Mode | Check | Passes when |
   | --- | --- | --- |
   | write | the changed test files and the tests of what was changed, one by one (`bun test ./<path>.test.ts`, or the project's runner), then `scripts.typecheck`, else `bun check` (`TEST-08`) | exit 0 |
   | review | every finding has `file:line`, the quoted line, an ID | none without them |
   | review | `git status --short` now and at step 2 | the same |

   Cannot run: `Not run`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently or only with real data or load), the rule, and why. The data-access shape (`DRZ-CORE-03`) and the line (`DRZ-CORE-01`) are the [Drizzle](../../docs/stack/typescript/drizzle.md) guide's; the version check and the key (`DF-MONO-04`, `DF-MONO-05`) are the data-flow guide's.

- **`DRZ-TX-03`** trap. Use `tx` for every operation inside a transaction, never the outer `db`. Why: `db` runs outside it with no visible error.
- **`DRZ-TX-05`** trap. A write that depends on a value read earlier (balance, stock, status) carries the condition in its own `where` and checks `returning()`, or locks the row with `for('update')` first; never a read, a check in code and an unguarded write. Why: under `read committed` another connection changes the row in between, and PGlite in tests cannot show it.

## Report

```text
Drizzle transaction <write|review>: <scope>: <n> files; drizzle-orm <version>
Changed: <file:line> — <what> (<ID>)                      # write
Findings: <file:line> — <ID> — `<line>` — <what breaks>   # review, critical first
Pass: <file>                                              # review
Checks: <check> → <result>; Not run: <check, why>
Open: <questions; project rules that differ; the concurrent test PGlite cannot run>
```
