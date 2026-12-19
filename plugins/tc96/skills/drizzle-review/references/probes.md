---
description: "Probes P0 to P8 of drizzle-review: how each runs, what it reveals, what the AST scan does not see."
---

# The probes

```bash
bash <skill-dir>/scripts/probes.sh .
```

| Probe | How | What it reveals |
| --- | --- | --- |
| **P0. Version line** | `drizzle-orm`, `drizzle-kit`, `drizzle-zod`, `zod` in `package.json`; the full decision is [project.md](../../drizzle/references/project.md) § 1 | which relations API and which Zod import apply; code written for the other line is [DRZ-CORE-01](../../drizzle/references/rules/core-version-line.md) |
| **P1. Client registration** | AST: the exported `relations()` x the object passed to `drizzle({ schema })` | [DRZ-REL-05](../../drizzle/references/rules/rel-register-in-client.md): `with` throws at runtime and `db.query.x` may be `undefined` |
| **P2. Snapshot chain** | journal entries x `*_snapshot.json` x `.sql` files, and each journal tag x its file; the checks are [migrations.md](../../drizzle/references/migrations.md) § Checking the migration folder | a hand-written or hand-edited migration ([DRZ-MIG-06](../../drizzle/references/rules/mig-never-edit-applied.md)): the next `generate` diffs from a stale state |
| **P3. push outside local** | `drizzle-kit push` in `package.json`, workflows, Dockerfiles, shell scripts | [DRZ-MIG-02](../../drizzle/references/rules/mig-generate-migrate.md); [DRZ-MIG-04](../../drizzle/references/rules/mig-one-workflow.md) when push and generate or migrate are both scripted |
| **P4. Schema** | AST | `DRZ-CORE-02` table not exported, `DRZ-SCHEMA-02` self-reference without `AnyPgColumn`, `DRZ-SCHEMA-04` frozen `.default(new Date())`, an index that is a strict prefix of another; the files are in `id-map.md` |
| **P5. Reads** | AST | `DRZ-RQB-01` a read inside a loop; `DRZ-RQB-02`, `03`, `04`; `DRZ-QUERY-02` `sql.raw` with a variable; `DRZ-QUERY-03` `sql` as a filter; listings without `limit`; offset without a unique tiebreaker |
| **P6. Writes** | AST | `DRZ-QUERY-04` no `where` or a filter that can collapse; `DRZ-QUERY-05`, `06`, `07`; `DRZ-TX-01`, `03`, `04`, `05` |
| **P7. Zod boundary** | AST | `DRZ-ZOD-01` hand-written duplicate (a `*.contract.ts` file is exempt); `02` `.extend()` over a column; `03` un-narrowed body or a response with a secret; `04` date without coercion; `05` replacement dropping `null`; `06` PATCH accepting `{}`; `07` untyped `jsonb`; the import line of a Zod 3.25 file ([project.md](../../zod/references/project.md) § 1) |
| **P8. Live integration tests** | run the suite with whatever unlocks the database tests | a test that never runs is not coverage; needs a database: if it did not run, say so |

Each AST finding is marked `high` (the shape is the defect) or `candidate` (suspicious; confirm by reading). The scan needs `node` or `bun` and the project's `typescript` package; when either is missing it says `SKIPPED` — then those probes are "not verified", never "no findings".

**If P1 fires, stop and report it first.** With the relational API switched off, every hand-built read is a **consequence, not a cause**, and criticizing each one is noise.

**P2 needs one more step to be conclusive:** on a clean tree, `drizzle-kit generate` should propose nothing. If it writes a migration, the chain is stale.

## What the scan does not see

- A race between two connections — `DRZ-TX-05` is flagged by shape (a read of a table, then an update of it), and confirmed by reading the condition.
- Whether a missing `limit` is a defect — a lookup table is bounded by design; a feed is not. That needs the product's answer.
- Query plans. "This could get slow" with no `EXPLAIN` and no row count is an opinion.
- Authorization beyond the row's owner — who may act on whose data is a product decision.
