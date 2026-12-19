---
name: drizzle-mutation
description: Writes and fixes Drizzle ORM writes on PostgreSQL (insert, upsert, guarded update, PATCH, scoped delete, transactions) and maps constraint errors. Not for reads (drizzle-query), schema (drizzle), Zod (drizzle-zod) or reviews.
docs:
  - /drizzle-team/drizzle-orm-docs
  - ../../docs/drizzle/drizzle-writes-and-transactions.md
  - ../../docs/drizzle/drizzle-orm.md
tags:
  - skill
  - drizzle
  - database
# Before finishing, run bunx tsc --noEmit and bun test; the result goes into the Delivery block.
rules:
  - DRZ-QUERY
  - DRZ-TX
  - DRZ-ZOD
hooks:
  Stop:
    - hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/bun-verify.sh" ] && exec "$d/bun-verify.sh"; done; exit 0'''
          timeout: 900
---

# drizzle-mutation

Write or fix the inserts, upserts, updates, deletes and transactions of one task, and prove what each guarantees: the rows it touches, that it cannot half-apply or double-apply, what a rollback or a constraint violation does to the caller. The table, the unique constraint a write needs, the client and the test database belong to `drizzle`. This skill owns `DRZ-QUERY-04` to `07` and `DRZ-TX-*`, whose bodies are the "Writes" §§ 1-5 and "Hub" § 6 notes of `docs:`.

## References

Read the section a step names, whole, when the step is reached.

| File | Holds | Read at |
| --- | --- | --- |
| [project.md](../drizzle/references/project.md) | which Drizzle line, the project's checks, the report, what needs the person's yes | step 1 (§ 1), step 4 (§ 2), § Report (§ 3) |
| [schema.md](../drizzle/references/schema.md) | `.unique()`, `uniqueIndex`, `.default()` and `$onUpdate`: what the database and the client fill | step 2, when a write needs a new constraint or default |
| [connection.md](../drizzle/references/connection.md) | the `Database`, `Transaction` and `Executor` types; `DrizzleQueryError` and `cause.code` | step 3 |
| [testing.md](../drizzle/references/testing.md) | the PGlite test database; what PGlite cannot prove (a race) | step 4 |
| [v1.md](../drizzle/references/v1.md) | what differs on 1.x | step 1, on `line 1.x` |
| [patterns.md](references/patterns.md) | eight write shapes worth copying, each with a test | step 3 |
| [antipatterns.md](references/antipatterns.md) | the grid with IDs and the file that holds each rule | steps 3 and 4 |
| [id-map.md](references/id-map.md) | where the body of each `DRZ-*` ID this skill cites lives | any finding |
| `scripts/self-check.sh` | the version line and the mutation-group AST scan | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

Context7 (the library id in `docs:`, topics `insert`, `update`, `delete`, `transactions`) only for a write API that neither these files nor the `drizzle` references cover.

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("does `tx.rollback()` reject?") | Answer from the rule with its ID. Write nothing. |
| A read, a listing, a relation | `drizzle-query`. |
| A table, a unique constraint, a column default, a migration | `drizzle`. |
| Validating the request body before the write | `drizzle-zod`. |
| A verdict on persistence that already exists | `drizzle-review`. |
| The route's status codes and idempotency contract | `http-contract`. |
| Drizzle not installed, or another version needed | Stop and ask as [project.md](../drizzle/references/project.md) § 4 says. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Which line.** Run [project.md](../drizzle/references/project.md) § 1 on the files the task touches; on `line 1.x` read [v1.md](../drizzle/references/v1.md) first. The write API barely differs between the lines, but the behaviour the Writes note marks *verified* was executed on 0.45.4: say so when the project is elsewhere.

2. **Four questions before the first line**, in order:

   | Question | Then |
   | --- | --- |
   | Which rows, exactly? | Every `update` and `delete` gets a `where` that names them: the owner and the id, not the id alone, when a user acts on their own data (`DRZ-QUERY-04`). A filter built from optional inputs must not collapse to `undefined`: `and()` of all-`undefined` is `undefined`, and `where(undefined)` is no filter. |
   | Can the key already exist? | An upsert on a **unique** column, `onConflictDoNothing` or `onConflictDoUpdate`, never a `select` then a conditional `insert` (`DRZ-QUERY-06`). The column is unique by [schema.md](../drizzle/references/schema.md) § Modifiers. Tree § 0.1. |
   | Does the write depend on a value read before it? | A balance, a stock count, a status: put the condition in the write's own `where` and read `returning()`, where an empty array means the condition failed; or lock the row with `.for('update')` inside a transaction (`DRZ-TX-05`). A transaction alone does not stop two requests from passing the same check. |
   | Is it more than one statement? | One `db.transaction` with `tx` in every call inside it (`DRZ-TX-01`, `DRZ-TX-03`). One statement is already atomic: do not wrap it. |

3. **Write it.** Start from the closest shape in [patterns.md](references/patterns.md). The function takes the database first and one typed input object ([DRZ-CORE-03](../drizzle/references/rules/core-function-shape.md)), and a function that runs inside a transaction takes the `Executor` of [connection.md](../drizzle/references/connection.md) § Typing what receives the client. The details that turn into bugs:
   - `undefined` means "leave it", `null` means "clear it" (`DRZ-QUERY-05`). A `set()` whose fields are all `undefined` throws `No values to set`: reject the empty PATCH before the query.
   - `values([])` throws (`DRZ-QUERY-07`): guard a list that can be empty, and chunk a very large one (65,535 bind parameters per statement).
   - `.returning()` can be empty, after `onConflictDoNothing` on a collision or an update whose `where` matched nothing. `const [row] = ...` is then `undefined`: decide what that means.
   - `tx.rollback()` rejects the awaited `db.transaction()` with `TransactionRollbackError` (`DRZ-TX-04`). Catch it when the rollback is an expected outcome, or throw a domain error when the caller needs the reason. A nested transaction spares the outer one only inside a `try`.
   - A constraint violation arrives as a `DrizzleQueryError`: branch on `cause.code` as [connection.md](../drizzle/references/connection.md) § Errors from the database says, and map `23505` (unique) and `23503` (foreign key) to 409 or 422, not 500.

4. **Prove it.**

   | Check | How | Passes when |
   | --- | --- | --- |
   | The guarantee | write the test that would have failed (the second identical request, the debit larger than the balance, the empty PATCH, the delete that must not touch another owner's rows) on the test database of [testing.md](../drizzle/references/testing.md) § The test database | it passes, and with the guard removed once it fails |
   | Scan | `bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh" .` | no `high` finding; each `candidate` read and settled |
   | Types and tests | the commands of [project.md](../drizzle/references/project.md) § 2 | exit 0 |

   The scan flags writes without `where`, filters that can collapse, `undefined` in `set`, unguarded `values(list)`, the outer `db` inside a transaction, nested transactions outside `try`, `rollback()` with no `TransactionRollbackError` handling, read-then-write sequences and multi-write functions without a transaction. A race between two connections cannot be reproduced on PGlite: report it as [testing.md](../drizzle/references/testing.md) § What PGlite cannot prove says, never as tested.

## Report

As [project.md](../drizzle/references/project.md) § 3 says, with one more line before `Checks`: `Atomicity: <which test proves the write cannot half-apply or double-apply>`. The `Changed` line cites each ID written in full.

## Example

A credit transfer debits with `update ... set balance = balance - x` after reading the balance in JavaScript, credits with the outer `db` inside the transaction, and deduplicates retries with a `select` on the idempotency key. Rewritten: the ledger insert with `onConflictDoNothing` on the unique key comes first (a replay returns the earlier entry), the debit carries `balance >= amount` in its `where` and an empty `returning()` throws `InsufficientFunds`, and every call uses `tx`. Tests cover the replay, the overdraft and an unknown account, rejected by the ledger's foreign key with `cause.code === '23503'`. Cites `DRZ-QUERY-06`, `DRZ-TX-03`, `DRZ-TX-05`.
