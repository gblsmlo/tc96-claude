---
title: Drizzle and Zod skills, context cost audit
kind: review
description: "Audit of the three Drizzle and Zod skills of the tc96 plugin (drizzle-schema, zod-write, zod-migrate) after commit f865fa9: what each loads into context, what can leave the skill body, and the acceptance criteria the judge applies to the change that trims them."
rules: [KNOW, WRITE]
---

# Drizzle and Zod skills, context cost audit

## Contents

1. Goal
2. Scope and measurement
3. Findings
4. What the change must do
5. What the change must not do
6. Acceptance criteria (the judge's checklist)

## 1. Goal

A skill body is loaded whole when the skill fires, and every file a step says
to read is loaded too. The goal: a body that says only what the agent does in
the task (the steps, the decision tables whose cells are rule IDs, the checks,
the report) and sends the agent to one guide section when it needs the rule
text or has a doubt. The rule text stays in the tool guides
(`plugins/tc96/docs/drizzle/`, `plugins/tc96/docs/zod/`,
`plugins/tc96/docs/schema-first/`).

## 2. Scope and measurement

Commit f865fa9 moved the schema rules to the guides and left three skills:
`drizzle-schema`, `zod-write`, `zod-migrate`. The skills `drizzle-query`,
`drizzle-mutation`, `drizzle-zod`, `drizzle-review` and `zod-review` no longer
exist; an earlier draft of this audit that listed them is replaced by this one.

Measured on 2026-12-19, branch `feat/schema-knowledge-layers` at f865fa9, with
`wc -c` and `wc -l`. Inference: tokens ≈ characters / 4.

| Skill | `SKILL.md` chars | lines | ≈ tokens | What its steps tell the agent to read on every run |
| --- | ---: | ---: | ---: | --- |
| drizzle-schema | 7,887 | 114 | 1,970 | step 1: the four guides of `rules:` whole (54,678 chars, ≈ 13,700 tokens) and the README (8,112) |
| zod-write | 7,653 | 128 | 1,910 | the sections step 3 names; one `grep` per prefix of `rules:` (10) |
| zod-migrate | 7,220 | 112 | 1,800 | Zod migrate sections and § Which Zod an import path selects |
| **Total** | **22,760** | | **5,690** | |

Baseline of the tools:

- `check_skill.py` on the three skills: exit 0, no finding.
- `bin/validate.sh`: exit 1 with 1,625 `fail` lines, none in the three skills
  or in `docs/drizzle/`, `docs/zod/`, `docs/schema-first/`. These failures
  predate this work.
- Evals: each skill has only `evals/trigger-queries.json`; no grader reads a
  report field.

## 3. Findings

Ordered by context cost. Line numbers are of f865fa9.

### F1. drizzle-schema loads four whole guides at step 1 (high)

- `drizzle-schema/SKILL.md:61`: "Read the guides of `rules:` from the project,
  the plugin guides when it has none." With `rules:` = `DRZ-CORE`,
  `DRZ-SCHEMA`, `DRZ-REL`, `DRZ-MIG` that is 54,678 characters, about seven
  times the skill body, on every run.
- It contradicts step 2 (`:71`, "Read each rule section the change touches")
  and the guides' own rule, `docs/drizzle/drizzle-orm.md:66` ("never open two
  satellites by default").
- References `:24` sends the agent to the README (8,112 chars) at step 1. The
  step 2 table already names each ID, and every guide heading starts with its
  ID (`## DRZ-MIG-07 …`), so the README is needed only for an ID not in that
  table.
- Fix: step 1 reads only the frontmatter (`version:`, `local-changes`) of the
  project's docs; rule sections are read at step 2, one per ID the change
  touches.

### F2. "Rules in force" boilerplate in all three skills (medium)

- References row: `drizzle-schema:30`, `zod-write:34`, `zod-migrate:28`.
- Hand-over row "the project's doc … has another major version, or lists the
  rule in `local-changes`": `drizzle-schema:46`, `zod-write:53`,
  `zod-migrate:47`.
- Step 1 of six lines, word for word the same: `zod-write:57-62`,
  `zod-migrate:51-56`. For `zod-write` it means one `grep` per prefix, ten in
  all.
- Fix: one short step 1 with one command (`grep -rlE "^defines:" docs` and the
  frontmatter of the matches), and what to do with a difference said once
  (follow the project, report under `Open`/`Divergence`). Drop the References
  row and the hand-over row that repeat it.
- Do not cite `KNOW-*` IDs in a skill: they are defined in this repository's
  `docs/foundations/`, not in the plugin, and a consumer project may not have
  them. Inference, from `KNOW-11` and the plugin docs having no `defines: KNOW`.

### F3. Hand-over rows the description already carries (medium)

- `drizzle-schema:37-40`: four "No skill" rows (reads, writes, Zod from a
  table, a verdict). The description already says "Not for reads, writes, Zod
  or reviews (no skill)". One row pointing to the ID table of
  `docs/drizzle/README.md` covers them.
- `zod-write:45-47`: three "No skill" rows (a verdict, where the contract
  lives, Drizzle-generated schemas). One row with the three guides covers them.
- Keep the rows a description cannot carry: question only, missing install or
  version, 1.x, non-PostgreSQL dialect, a remote database, the `generate`
  rename prompt, a change that rejects data in use, a dependency pinned to
  Zod 3.

### F4. The same fact said several times in one skill (medium)

- drizzle-schema, a remote database: hand-over `:44`, yes table `:57`, step 4
  `:84`, step 6 `:97`. Say it once in the hand-over table; the steps cite
  `DRZ-MIG-08`.
- drizzle-schema, 1.x: hand-over `:42` and References `:29`.
- zod-migrate, "rejects data": step 5 `:85-89` says it twice and also points
  to the hand-over row `:45`.
- zod-write and zod-migrate, the nesting of Zod 3 in Zod 4: `zod-write:76-78`,
  `zod-migrate:72-75`, both restating Zod migrate § Which Zod an import path
  selects.

### F5. Prose that restates the guide instead of deciding (medium)

- drizzle-schema step 4 `:84`, about 130 words: explains that `generate`
  needs no database and restates `DRZ-MIG-01`, `-04`, `-06`. A table
  "Database | Do | IDs" (push, migrations, an applied migration, a
  relation-only change) decides the same in fewer words.
- zod-write step 2 tail `:73-78`: the Zod 3 / `zod/mini` / nesting cases are
  decisions written as prose. They fit as rows of the step 2 table.
- zod-write ZodError triage `:94-98`: maps issue codes to step 3 rows. Keep the
  mapping (the guide's § Issue codes, `docs/zod/zod-error.md:319`, lists the
  codes but not which step 3 row each leads to), as a short table or column.
- zod-write step 5 `:101-107`: keep the three test cases (they add to `SCH-11`
  what Zod needs: `ZOD-ERROR-04`, the inferred types); shorten.

### F6. Small defects (low)

- `zod-write:101`: "runner.    Cases" — stray spaces.
- `zod-write:108-110` and `zod-migrate:90-92`: the same command preamble
  before the check table; it fits in the table's `How` column.

### Not a finding

- Text shared between `zod-write` and `zod-migrate` (install asks, version
  command). Only one of the two loads in a task, so extracting it to a shared
  reference adds a read and saves nothing. Shorten it in place.
- The `grep` of `zod-migrate` step 3 (`:78`): it is the only place the Bad
  forms are turned into a search, and the agent runs it. Keep it.
- The `Needs the person's yes` table of drizzle-schema: required by
  `skill-creator/references/rules.md` § Writing ("written once").

## 4. What the change must do

1. Use `tc96:skill-creator` and follow `references/rules.md`, its
   fresh-agent check included.
2. Fix F1 to F6 in the three `SKILL.md` files.
3. When text leaves a body, check that a guide section holds it. If none does,
   and it is a rule, add it to the guide section that owns its ID; procedure
   stays in the skill.
4. Keep in each body: the purpose paragraph, `## References`, the hand-over
   rows of F3, the yes table (drizzle-schema), the numbered steps with their
   decision tables, the `Check | How | Passes when` tables, the report block
   with all its fields, and `## Links`.
5. Size target: each `SKILL.md` at or under 5,000 characters; the three at or
   under 14,000 (−38 %). No step reads a whole guide by default.
6. Report before and after per skill, with `wc -c` and `wc -l`, and the
   fresh-agent findings with their count.

## 5. What the change must not do

- Change a `description`, `name`, `tags` or `rules:` frontmatter.
- Change a rule's meaning, renumber or remove an ID, or define a rule in a
  skill (`KNOW-01`).
- Remove a report field.
- Touch other skills, other docs, or `docs/reviews/`.
- Commit. The person reviews and commits.

## 6. Acceptance criteria (the judge's checklist)

| # | Check | How | Passes when |
| --- | --- | --- | --- |
| A1 | Size | `wc -c` on the three `SKILL.md` | each ≤ 5,000; total ≤ 14,000 |
| A2 | No whole-guide read | read every "read" instruction of each step | no step loads a guide whole by default; drizzle-schema step 1 reads only frontmatter |
| A3 | F1–F6 fixed | read each cited place in the new files | no finding of § 3 left |
| A4 | Nothing lost | for each removed passage, find it in a guide section or in another line of the skill | every removed rule or decision has a home |
| A5 | Steps still executable | read each skill as an agent with no context, for: a new project, an existing one, a question only, a missing install, Zod 3 installed, Drizzle 1.x, a remote database | each step says what to open and what to decide |
| A6 | Pointers resolve | `check_skill.py` on the three skills | exit 0, no finding |
| A7 | Validation | `bin/validate.sh`, `fail` lines that name the three skills or the zod, drizzle or schema-first docs | none (the 1,625 others predate the change) |
| A8 | Frontmatter | `git diff` on the three frontmatters | no change |
| A9 | Report fields | diff of each report block | every field kept |
| A10 | Scope | `git status --short` | only the three `SKILL.md`, and guide sections where § 4 item 3 applied |
