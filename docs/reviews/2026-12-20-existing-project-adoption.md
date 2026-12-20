---
title: Proposal — auditing and adopting the harness in an existing monorepo
kind: review
description: "Plan to bring an existing TypeScript monorepo, one that bin/new-project.sh did not create, under the tc96 harness step by step: the adoption levels from L0 (machine) to L6 (boundaries enforced), ordered from the least to the most impact (tooling, stack, architecture), the audit checklist of each level with its status and pass condition, how a difference becomes a decision taken in the session, how to install the templates without losing the project's own files, where the project tracks what is left, the project-audit skill, the order of the work and the owner's decisions. Read before auditing or migrating an existing project."
status: accepted
rules: [KNOW, WRITE, DOC, ARCH, ARCH-APP, DF-MONO, TOOL, TEST]
---

# Proposal: auditing and adopting the harness in an existing monorepo

## Contents

1. Goal
2. What exists today
3. Adoption levels
4. Audit checklist
5. A difference is a decision
6. Installing into an existing project
7. Where the project tracks what is left
8. Migrating, from the least to the most impact
9. What this repository adds
10. Order of the work
11. Decisions
12. Acceptance criteria
13. Projects under adoption

## 1. Goal

Three existing monorepos move to the rules of the `monorepo` template and its
foundations, one small step at a time, each step its own pull request and each
one green. For any of them, at any moment, one skill answers two questions:

- **Where is it?** The highest adoption level (§ 3) whose checks all pass.
- **What is next?** The first check that does not pass, with the command,
  decision or skill that settles it.

The audit changes nothing. Installing and migrating are separate steps, each
recorded in the project.

## 2. What exists today

| Piece | Does | Gap for an existing project |
| --- | --- | --- |
| `bin/doctor.sh` | checks this machine against the repo | nothing about a project |
| `bin/new-project.sh --monorepo` | copies `base/` and `monorepo/`, projects the docs of `knowledge.txt`, keeps existing files unless `--force` | an existing `AGENTS.md` is skipped whole, not merged |
| Projection frontmatter (`version`, `origin`, `local-changes`) | says which origin version a project took | no command compares it with the plugin's current origin |
| `mono-review` | audits `ARCH-*`, `ARCH-APP-*`, `DF-MONO-*` with findings and staged fixes | needs the maps (`STRUCTURE.md`, the catalog) filled; keeps no record |
| `react-review`, `tanstack-review`, `zod`, `drizzle-*`, `elysia` | review one stack each | nothing says which apply to a project |
| Feature Architecture § 13, "Adopting it in an existing repository" | the order of the structural moves, one pull request each | no place in the project records which step it reached |

## 3. Adoption levels

The levels go from the least to the most impact on the code (decision D-4):
docs, then tooling, then the stack, then the architecture (boundaries and
capabilities). A level counts only when every check of it and of the levels
below passes (D-3), so the next step is always the lowest check that does not
pass.

| Level | Name | The project has | Impact on code |
| --- | --- | --- | --- |
| L0 | Harness | the machine runs the tc96 plugin (`bin/doctor.sh`) | none |
| L1 | Installed | the template files and the projected docs, the project's own files kept | none: docs only |
| L2 | Current | each projection at its origin's version, or the difference in `local-changes` | none: docs only |
| L3 | Tooling | Bun, the scripts of `TOOL-02`, one formatter, a linter, git hooks, CI on the same scripts, workspace dependencies declared | config, `package.json` |
| L4 | Stack | `docs/REQUIREMENTS.md` lists the versions in use; the stack reviews that apply return no critical finding | code, inside each library's use |
| L5 | Architecture | `docs/STRUCTURE.md` and the capability catalog describe the repository; `mono-review` returns no critical finding | code moves between packages |
| L6 | Enforced | the import checks of Feature Architecture § 13 are listed in `ARCHITECTURE.md` and run as errors in CI | CI config |

## 4. Audit checklist

`scripts/audit.sh` of the `project-audit` skill runs every check that a
command can settle; a check that needs judgment comes out as `judge` and the
skill hands it to the review skill named.

| Status | Means |
| --- | --- |
| `pass` | the check holds |
| `fail` | the check does not hold; the line says what to change |
| `decide` | the project does it another way; the person decides in the session (§ 5) |
| `judge` | a review skill settles it; the line names the skill, and a record with `Audit: <key>` keeps the verdict |
| `skip` | the check does not apply (no such file, no such library) |

| Key | Level | Passes when | Rule |
| --- | --- | --- | --- |
| `install.agents` | L1 | `AGENTS.md` has the sections Commands, Boundaries, Which source wins, References | `KNOW-07` |
| `install.claude` | L1 | `CLAUDE.md` is `@AGENTS.md` | `KNOW-07` |
| `install.settings` | L1 | `.claude/settings.json` holds every deny of the template | README § Templates |
| `install.docs` | L1 | every file a new monorepo gets exists | `KNOW-12` |
| `install.size` | L1 | `AGENTS.md` and `CLAUDE.md` under 200 lines | `KNOW-07` |
| `docs.version` | L2 | each projection carries its origin's `version` | `KNOW-04`, `KNOW-12` |
| `docs.drift` | L2 | a projection at the origin's version equals it, or lists its changes in `local-changes` | `KNOW-12` |
| `tool.bun` | L3 | `bun.lock`, no other lockfile, `packageManager` is Bun if set | `TOOL-05` |
| `tool.scripts` | L3 | root scripts `typecheck`, `lint`, `test` and a format check | `TOOL-02` |
| `tool.formatter` | L3 | one formatter at the root, none in a workspace; Bun's, or a decision | `TOOL-01` |
| `tool.linter` | L3 | `lint` runs Bun's linter, or a decision | `TOOL-01` |
| `tool.githooks` | L3 | a hook manager installed by `prepare` | `TOOL-06` |
| `tool.ci` | L3 | a CI workflow runs the scripts, none with a fix or write flag | `TOOL-02`, `TOOL-03` |
| `tool.deps` | L3 | every import of another workspace is declared in the importer's `package.json` | `TOOL-12` |
| `stack.requirements` | L4 | `docs/REQUIREMENTS.md` names every root dependency and catalog entry, no placeholder | `DOC-*` |
| `stack.review` | L4 | each stack review that applies returns no critical finding | `judge` |
| `arch.structure` | L5 | `docs/STRUCTURE.md` names every workspace, no placeholder | `ARCH-01` |
| `arch.catalog` | L5 | each `packages/core/<c>` is in `docs/capabilities/README.md` and has `docs/capabilities/<c>.md` | `ARCH-01` |
| `arch.review` | L5 | `mono-review` returns no critical finding | `judge` |
| `enforce.table` | L6 | `ARCHITECTURE.md`, Enforcement, has rows and no placeholder | Feature Architecture § 13 |
| `enforce.planted` | L6 | a planted wrong import fails CI | `judge` |

The report ends with the level reached and the first check that does not pass.

## 5. A difference is a decision

A project may do a thing its own way: another formatter, linter or hook
manager, a folder name (decision D-2). The audit does not fail it; it marks it
`decide`. The skill then lays out the gains and losses of keeping the
project's way against moving to the harness's, and the person decides in the
session. Either way, the decision becomes a record in `docs/decisions/` with a
line `Audit: <key>`; from then on the check passes. The skill never decides
for the person.

## 6. Installing into an existing project

One pull request, on its own branch, with no code change (`TOOL-11`).

1. Run the audit; keep its report.
2. `bin/new-project.sh --monorepo --dry-run --target <project>`: list every
   file it would skip.
3. Run it without `--dry-run`. Nothing existing is replaced.
4. For each skipped file the template also has (`AGENTS.md`,
   `.claude/settings.json`): merge by hand, keeping the project's content under
   the template's headings. Never `--force` on these.
5. Write `docs/decisions/0001-adopt-tc96.md`: the audit report and the plan of
   § 8.
6. Run the audit again: L2 passes.

## 7. Where the project tracks what is left

No new file: the template already has the places.

| What | Where in the project |
| --- | --- |
| The baseline and every deliberate difference | `docs/decisions/0001-adopt-tc96.md` and later decisions, each with `Audit: <key>` |
| The level reached, per capability and dimension | `docs/QUALITY_SCORE.md`, Scoreboard |
| Each check or finding still open | `docs/QUALITY_SCORE.md`, Gaps, "Tracked in" naming the issue |
| The step of Feature Architecture § 13 reached | `ARCHITECTURE.md`, "Decisions in force" |

## 8. Migrating, from the least to the most impact

One pull request per row; a structural move never shares a pull request with a
behavior change (`TOOL-11`). The audit is the gate between rows.

| Phase | Pull requests | Gate |
| --- | --- | --- |
| Docs | the install of § 6 | L2 |
| Tooling | one per `tool.*` check that fails or is decided to move | L3 |
| Stack | `REQUIREMENTS.md`; then one per stack review, by severity | L4 |
| Architecture: boundaries | path aliases; extract what is already generic; doors and consumers (Feature Architecture § 13, steps 1, 2 and 4) | `mono-review` scans `ARCH-08`, `ARCH-09` clean |
| Architecture: capabilities | one capability moved whole per pull request, smallest first, through `mono-write` (§ 13, step 3) | L5 |
| Enforcement | cycle check, then path rules one layer at a time, as errors (§ 13, steps 5 and 6) | L6 |

## 9. What this repository adds

| # | Piece | Place |
| --- | --- | --- |
| 1 | `project-audit` skill: runs `scripts/audit.sh`, lays out each `decide`, hands each `judge` to its review skill, writes nothing | `plugins/tc96/skills/project-audit/` |
| 2 | the list of files a new monorepo gets, and the template denies, that the script checks; `bin/validate.sh` fails when they drift from `tests/consumers/monorepo` and `templates/base` | `plugins/tc96/skills/project-audit/references/` |
| 3 | a legacy fixture with known results at each level, and `tests/audit.sh` comparing the report line by line, run by `bin/validate.sh` | `tests/fixtures/legacy-monorepo/` |
| 4 | a command that brings a projection to its origin's version (`docs.version`) | later: `bin/new-project.sh --sync-docs` |

## 10. Order of the work

1. This proposal, accepted with § 11.
2. The fixture and `tests/audit.sh`: they define what the audit says.
3. `scripts/audit.sh` until `tests/audit.sh` passes.
4. The `project-audit` skill around it.
5. The audit on `tc96-mono`, read-only; § 13 filled.
6. The install pull request of `tc96-mono` (§ 6), then the phases of § 8.
7. `--sync-docs`, when the first projection falls behind its origin.
8. The other two projects, in the same way.

## 11. Decisions

Answered by the owner.

| # | Question | Answer |
| --- | --- | --- |
| D-1 | Audit as a plugin skill or as a script in `bin/`? | A skill. |
| D-2 | Does a project's own toolchain fail? | No: it passes with a decision record that names gains and losses; the decision is taken in the session. |
| D-3 | Are levels cumulative? | Yes. |
| D-4 | In which order do the changes land? | From the least to the most impact: tooling, stack, architecture (boundaries, then capabilities). |
| D-5 | Which project goes first? | `tc96-mono`. |

## 12. Acceptance criteria

- The audit on the legacy fixture prints the expected report and leaves the
  fixture unchanged.
- The audit on `tests/consumers/monorepo` reaches L2 and stops at `tool.bun`
  (it has no code).
- A decision record with `Audit: <key>` turns that `decide` into `pass`.
- `bin/validate.sh` passes.

## 13. Projects under adoption

Filled from the first read-only audit of each project.

| Project | Level | First check that does not pass | Next pull request |
| --- | --- | --- | --- |
| `tc96-mono` | L0 | `install.agents`: `AGENTS.md` lacks Boundaries, Which source wins, References; also no `CLAUDE.md`, no `.claude/settings.json`, 43 template files missing, its own `docs/README.md` where the projection goes | Docs: install (§ 6), merging its `docs/architecture/`, `docs/guidelines/` and `docs/README.md` into the template's maps |
| ... | ... | ... | ... |
| ... | ... | ... | ... |
