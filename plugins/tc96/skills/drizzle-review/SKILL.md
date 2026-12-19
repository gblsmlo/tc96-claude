---
name: drizzle-review
description: Reviews existing Drizzle ORM and PostgreSQL persistence read-only (schema, migrations, queries, transactions, Zod boundary) with probes and an AST scan, citing DRZ-* IDs. Not for writing code (drizzle, drizzle-query, -mutation, -zod).
docs:
  - /drizzle-team/drizzle-orm-docs
  - ../../docs/drizzle/drizzle-orm.md
  - ../../docs/drizzle/drizzle-reads-and-relations.md
  - ../../docs/drizzle/drizzle-writes-and-transactions.md
  - ../../docs/drizzle/drizzle-zod.md
tags:
  - skill
  - drizzle
  - database
  - review
rules:
  - DRZ-QUERY
  - DRZ-RQB
  - DRZ-TX
  - DRZ-ZOD
---

# drizzle-review

Give a verdict on persistence that already exists (schema, migrations, repositories, queries, the Zod schemas that feed them): run the probes, scan in the order that fails most, and report the findings ranked by severity, each with a `file:line` and the ID of the rule that decides it. The review changes no file and holds no rule text: `references/id-map.md` says which file of `drizzle`, `drizzle-query`, `drizzle-mutation` or `drizzle-zod` holds each ID.

## References

Read the section a step names, whole, when the step is reached.

| File | Holds | Read at |
| --- | --- | --- |
| [id-map.md](references/id-map.md) | every `DRZ-*` ID and the file that holds its body; generated | step 1, before the first finding |
| [project.md](../drizzle/references/project.md) | which Drizzle line, the report, what needs the person's yes | step 1 (§ 1), § Report (§ 3) |
| [migrations.md](../drizzle/references/migrations.md) | the checks of the migration folder | step 1, for P2; step 2 |
| [v1.md](../drizzle/references/v1.md) | what differs on 1.x | step 1, when P0 says `line 1.x` |
| [testing.md](../drizzle/references/testing.md) | the statement counter a read finding becomes a test with | step 4 |
| [probes.md](references/probes.md) | P0 to P8: how each runs, what it reveals, what the scan does not see | step 1 |
| [scan-and-severity.md](references/scan-and-severity.md) | the scan order by failure frequency, and the severity table | steps 2 and 3 |
| [report-and-cut.md](references/report-and-cut.md) | the finding format, and finding x opinion | step 3 |
| [antipatterns.md](references/antipatterns.md) | the grid with IDs, and the rows without an ID | step 2 |
| [closing.md](references/closing.md) | turning a probe into a test, what needs a product decision | step 4 |
| `scripts/probes.sh` | runs P0 to P7 | step 1 |
| `scripts/drizzle-scan.mjs` | the AST scan behind P1 and P4 to P7; the build skills' self-checks call it too | step 1 |
| `scripts/generate-id-map.sh` | regenerates `id-map.md` in every `drizzle-*` skill from the foundation's rule files and the notes of the `docs:` front matter | after a rule changes |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

The Zod rules behind the boundary findings are the `zod` skill's; Context7 (the library id in `docs:`) only for an API no file here covers.

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only | Answer from the rule with its ID. Write nothing. |
| Writing or fixing a read | `drizzle-query`. |
| Writing or fixing an insert, update, delete or transaction | `drizzle-mutation`. |
| A table, relation, client or migration to write | `drizzle`. |
| Writing request or response schemas | `drizzle-zod`; a Zod schema with no table, `zod`, and its verdict `zod-review`. |
| Modeling, indexes, constraints, RLS in the database | `PostgreSQL`. |
| The suite that should cover this | `bun-test-review`, `test-review`. |
| The HTTP contract the route exposes | `http-review`. |
| Drizzle not found in the project | Stop and ask as [project.md](../drizzle/references/project.md) § 4 says. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Probe before reading.** Run `bash "${CLAUDE_SKILL_DIR}/scripts/probes.sh" .` and read [probes.md](references/probes.md). The AST scan marks each finding `high` or `candidate`: a `candidate` is a pointer for reading and becomes a finding only when the code confirms it. A probe the script prints as `SKIPPED` is **not verified**.

   | Probe | Reading |
   | --- | --- |
   | P0 | the version line decides which relations API and which Zod import apply ([project.md](../drizzle/references/project.md) § 1) |
   | P1 | the mandatory stop: report it first and do not criticize each hand-built read, which is a consequence ([DRZ-REL-05](../drizzle/references/rules/rel-register-in-client.md)) |
   | P2 | needs one more command: `drizzle-kit generate` on a clean tree must propose nothing ([migrations.md](../drizzle/references/migrations.md) § Checking the migration folder) |

2. **Scan in the order that fails most**, as [scan-and-severity.md](references/scan-and-severity.md) lists it: client and schema boundary, migrations, reads that multiply queries, reads without a ceiling, index x predicate, writes and transactions, projection and raw SQL, boundary validation. `DRZ-RQB-01` pays most: one read per item inside a loop. `DRZ-TX-05` is the one reading misses most: a balance read, checked in JavaScript, then updated passes every single-request test. A finding that invalidates the next ones stops the interior review: report the change of shape.

3. **Classify and report.** Severity from [scan-and-severity.md](references/scan-and-severity.md) § Severity; measured cost beats assumed cost. Each finding has the four parts of [report-and-cut.md](references/report-and-cut.md), with a `file:line`; for a probe, paste the script's output. A defect with no rule cites the section, or goes under "Suggestions (no rule)"; never invent an ID.

4. **Close** as [closing.md](references/closing.md) says: probes become tests, the database's own constraints are checked first, product decisions become questions with options, the order is by severity, and a probe that did not run is `not verified`.

## Report

The three parts, in this order, ending the response:

1. Findings, one table ordered by severity (Blocking, High, Medium, Low), never by file:

   | Severity | file:line | Finding | ID | Smallest fix |
   | --- | --- | --- | --- | --- |

   Every row has a `file:line` and an ID written in full (`DRZ-QUERY-04`), or the section when no rule exists.
2. Probe output, pasted verbatim for each probe or scan you ran.
3. The `Drizzle:` and `Checks` lines of [project.md](../drizzle/references/project.md) § 3; each probe that did not run goes under `not run`, with why.

## Example

A tasks repository: P1 shows `usersRelations` exported and **absent** from `drizzle({ schema })`, a finding that invalidates the others, reported first. After it, P5 points at a listing that calls the aggregate read once per row inside `Promise.all` (`DRZ-RQB-01`), P6 at a `tx.update` preceded by a read of the same balance with the check in JavaScript (`DRZ-TX-05`), and P7 at `createInsertSchema(tasks)` used whole as the body, so a caller can set `ownerId` (`DRZ-ZOD-03`, blocking).
