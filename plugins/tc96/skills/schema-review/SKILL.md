---
name: schema-review
description: Reviews a change's schemas read-only against Schema First (SCH-* IDs): kind and place, one source, allow-lists, transport, contract entry, drift tests, breaking changes; runs the Zod and drizzle-zod scans. Fixes: schema-write.
tags:
  - skill
  - schema
  - contract
  - review
rules:
  - DRZ-ZOD
  - SCH@^1
---

# schema-review

Give a verdict on the schemas of a PR, a branch, a folder or a set of
files: the kind of each schema, what the scans find, what each checklist
row finds by reading, and the findings ranked by severity, each citing the
`SCH-*` rule of Schema First that decides it, or the tool rule a scan
reports. The review changes no file.

## References

Read the section a step names, whole, when the step is reached.

| File | Holds | Read at |
| --- | --- | --- |
| [Schema First](../../docs/schema-first/README.md) | the kinds (§ 2), the body of each `SCH-*` rule (§ 11), the antipatterns (§ 12), how to cite a finding (§ 13) | step 2 (§ 2), step 4 (§§ 11-13) |
| [checklist.md](references/checklist.md) | one row per `SCH-*` rule: how to check it, by kind; the severity table | step 4 (§ 1), step 5 (§ 2) |
| [project.md](../schema-write/references/project.md) | what to read in the project (the shape, the contracts, the table, the route, the consumers) | step 1 (§ 1) |
| `../schema-write/scripts/check_entry.py` | the entry check (`SCH-05`); options and exit codes in [proofs.md](../schema-write/references/proofs.md) § 3 | step 3 |
| `../zod-review/scripts/zod_scan.py` | the Zod scan; options and exit codes in zod-review's SKILL.md § References | step 3 |
| `../drizzle-zod/scripts/self-check.sh` | the drizzle-zod scan: hand-written copies of a table, un-narrowed generators, secrets in a select schema | step 3 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("is a form schema that picks from the contract a copy?") | Answer from the Schema First section and `SCH-*` ID. Review nothing. |
| A request to fix what the review found | Report first, then ask "Fix the findings with `schema-write`, one at a time?" and wait. |
| A request to write a schema | `schema-write`. |
| Every Zod rule of the files (34 rows), beyond what the scan reports | `zod-review`. |
| Drizzle persistence beyond its Zod boundary: tables, migrations, queries | `drizzle-review`. |
| The HTTP contract a route exposes: method, status, error body | `http-review`. |
| The outcome classes, refusals, key and version of a flow | Data Flow ([README](../../docs/data-flow/README.md) § 12): cite `DF-*`, never `SCH-*`. |
| No schema in scope | Say so and stop. |
| `python3` or `node`/`bun` missing | Skip the scan that needs it, answer its checklist rows by reading, and write `not run: <scan> (<tool> missing)` in `Checks`. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Set the scope and read the project.**

   | Request | Files | Changed lines |
   | --- | --- | --- |
   | files or a folder | those files | all lines |
   | a PR | `gh pr diff <number> --name-only` | the `+c,d` part of each `@@` header of `gh pr diff <number>`: lines `c` to `c+d-1` |
   | a branch | `git diff --name-only --diff-filter=d <base>...HEAD`, where `<base>` is the branch it will merge into (`main` when nobody says) | the `@@` headers of `git diff -U0 <base>...HEAD -- <file>`, read the same way |

   Keep the files that declare or parse a schema (`grep -lE "from ['\"](zod|zod/v4|drizzle-zod|drizzle-orm/zod)['\"]|createServerFn|\bt\.Object\("`).
   Do the rows "The shape", "Contracts that exist", "The table", "The
   route" of project.md § 1. For a changed contract, add its consumers
   (row "Consumers, when a contract changes").
2. **Name each schema's kind.** Walk Schema First § 2 for every schema in
   scope; write down `<file:line> — <name> — kind <n>`. A schema that fits
   no row, or sits outside the place of its row, is an `SCH-01` finding.
3. **Scan.**

   | Scan | How | On |
   | --- | --- | --- |
   | Entry | `python3 ${CLAUDE_SKILL_DIR}/../schema-write/scripts/check_entry.py [--allow <contract entry> ...] <contract files>` | kind 1 files |
   | Zod | `python3 ${CLAUDE_SKILL_DIR}/../zod-review/scripts/zod_scan.py <files>` | every file in scope |
   | drizzle-zod | `bash ${CLAUDE_SKILL_DIR}/../drizzle-zod/scripts/self-check.sh <package folder>` | packages holding kind 3 |

   `${CLAUDE_SKILL_DIR}` is this skill's folder, set by Claude Code. For a
   PR or a branch, a line on a changed line, or on a consumer's line that
   uses the changed schema, is in the change; any other is pre-existing.
   checklist.md § 1 says which `SCH-*` row each scan line answers.
4. **Walk the checklist.** checklist.md § 1, every row, in order, on every
   schema by its kind. A row passes, fails (a finding), or does not apply
   (one line saying why).
5. **Confirm each finding.** Read the rule in Schema First § 11 and the
   code. A finding names the line and shows how the code breaks the rule;
   a scan `candidate` the code does not confirm is dropped. Set the
   severity with checklist.md § 2. Findings on the same line merge into
   the one with the highest severity. A tool ID from a scan (`ZOD-*`,
   `DRZ-ZOD-*`) is kept, with the `SCH-*` it encodes in parentheses.

## Report

Change no file. End with this block, in this order; leave a line out only
when it has nothing to say.

```text
Scope: <files> — shape <single|mono|bff>
Kinds: <file:line> — <name> — kind <n>
Findings: <file:line> — <SCH-ID or tool ID (SCH-ID)> <severity> — <one sentence> (critical first)
Not applicable: <checklist row> — <why>
Pre-existing: <file:line> — <ID> <severity> — <one sentence>
Checks: entry → <exit>; zod scan → <exit>; drizzle-zod scan → <exit>; not run: <which and why>
Open: <each question the code does not settle>
```

Each finding is cited as Schema First § 13 shows.
