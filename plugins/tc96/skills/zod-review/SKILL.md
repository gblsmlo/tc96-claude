---
name: zod-review
description: Reviews existing Zod code read-only with a 34-row checklist and a scan, reporting each finding with file:line, a zod rule ID and a severity. Not for writing or fixing schemas (zod) or Drizzle persistence (drizzle-review).
tags:
  - skill
  - zod
  - validation
  - review
---

# zod-review

Give a verdict on the Zod code of a PR, a branch, a folder or a set of
files: which API each file is on, what the scan finds, what each checklist
row finds by reading, and the findings ranked by severity, each citing the
rule that decides it. The review changes no file.

## References

Read the section a step names, whole, when the step is reached. This skill
needs its sibling `zod`, which owns the rules and the report shape.

| File | Holds | Read at |
| --- | --- | --- |
| [project.md](../zod/references/project.md) | which Zod a file uses, what needs the person's yes, the report | step 1 (§ 1), § Report (§ 3) |
| [checklist.md](references/checklist.md) | the 34 checks with the link to each rule file, the severity table, which rows the scan answers | step 2 (§ 3), step 3 (§ 1), step 4 (§ 2) |
| `../zod/references/rules/` | the body of each rule; checklist.md § 1 links the file of each ID | step 4 |
| [zod-3.md](../zod/references/zod-3.md) | the Zod 3 form of each API | step 3, for a file on Zod 3 |
| [testing-schemas.md](../zod/references/testing-schemas.md) | what a schema's tests cover | step 3, row 27 |
| `scripts/zod_scan.py` | the scan, below | step 2 |

`python3 ${CLAUDE_SKILL_DIR}/scripts/zod_scan.py <file-or-folder> [...]`
reads the files that import zod and changes nothing (`${CLAUDE_SKILL_DIR}`
as project.md § 1 defines it). It needs Python 3.8 or later and
`../zod/scripts/zod_version.py`, which decides each file's API; a
file whose API is unknown is scanned as Zod 4. It skips `node_modules`,
`.git`, `.claude`, `.worktrees`, `dist`, `build`, `.next`, `.turbo` and
`coverage`. It prints one line per match,
`file:line: ZOD-ID high|candidate message`, then
`N findings (H high, C candidate) in F file(s)`.

| Exit | Means |
| --- | --- |
| 0 | no match |
| 1 | at least one match |
| 2 | wrong arguments or a path that does not exist; nothing was scanned |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("is `z.coerce.boolean` safe for env vars?") | Answer from the rule file checklist.md § 1 links, with its ID. Review nothing. |
| A request to fix what the review found | Report first, then ask as project.md § 4 says (row "Fix what a review found"). On the yes, fix with `zod`, one finding at a time. |
| A request to write a new schema | `zod`. |
| A request another skill owns | The skill in § Related skills. |
| No file in scope imports zod | Say so and stop. |
| A file is `api unknown` with two import paths | Review it as Zod 4, and put the question project.md § 1 gives for that case under `Open`. |
| `python3` is missing or older than 3.8 | Skip step 2, decide each file's API by hand as project.md § 1's last row says, answer every row of checklist.md § 1 by reading, and write `not run: scan (python3 missing)` in `Checks`. |

## Steps

1. **Set the scope and read the project.**

   | Request | Files | Changed lines |
   | --- | --- | --- |
   | files or a folder | those files | all lines |
   | a PR | `gh pr diff <number> --name-only` | the `+c,d` part of each `@@` header of `gh pr diff <number>`: lines `c` to `c+d-1` |
   | a branch | `git diff --name-only --diff-filter=d <base>...HEAD`, where `<base>` is the branch it will merge into (`main` when nobody says) | the `@@` headers of `git diff -U0 <base>...HEAD -- <file>`, read the same way |

   Drop every listed path that no longer exists (deleted or renamed away).
   Add the importers of each changed file: the files in the same package
   (the folder of the nearest `package.json`, without `node_modules`)
   whose import line names it, found with
   `grep -rlE "from ['\"][^'\"]*/<file name without extension>(\.[cm]?[jt]sx?)?['\"]" <package folder> --exclude-dir=node_modules`.
   An importer is in scope with all its lines that use the changed
   schema. Do [project.md](../zod/references/project.md) § 1 on the
   scope and write down each file's API.
2. **Scan.** Run the scan on the scope. Read checklist.md § 3 for what each
   line answers. For a PR or a branch, a line on a changed line, or on an
   importer's line that uses the changed schema, is in the change; any
   other line is pre-existing.
3. **Walk the checklist.** Do checklist.md § 1, every row, in order, on
   every file in scope, by its API column. A row passes, fails (a
   finding), or does not apply (one line saying why).
4. **Confirm each finding.** Open the rule file the row links. A finding
   names the line and shows how the code breaks the rule; a `candidate`
   the code does not confirm is dropped. Set the severity with
   checklist.md § 2. Findings on the same line merge into the one with
   the highest severity.

## Report

As [project.md](../zod/references/project.md) § 3 says, with its
review lines. Change no file.

## Related skills

| Situation | Skill |
| --- | --- |
| Writing or fixing schemas, tests or a Zod 3 to Zod 4 upgrade | `zod` |
| Drizzle schema, migrations, queries and the table-derived Zod schemas | `drizzle-review` |
| The HTTP contract a route exposes | `http-review` |
| React components and forms that consume the schemas | `react-review` |
| The quality of an existing test suite | `bun-test-review` |
