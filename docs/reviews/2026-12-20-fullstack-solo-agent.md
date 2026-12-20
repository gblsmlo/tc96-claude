---
title: Proposal — the fullstack-solo agent
kind: review
description: "Plan to create fullstack-solo, one main agent that takes a delivery through search, plan, build, test and ship, absorbing the cycles of the old planning-orchestrator, planning-lead and fullstack-orchestrator agents, helped by one skill per stage. Lists what each old agent did, what the new one keeps and drops, what it never does, the stage skills, which exist today, the order of the work and the owner's decisions. Read before writing the agent or its stage skills."
status: proposed
rules: [KNOW, WRITE, ARCH, DF, SCH, TEST]
---

# Proposal: the fullstack-solo agent

## Contents

1. Goal
2. What the old repository had
3. What fullstack-solo keeps, merges and drops
4. What fullstack-solo never does
5. The five stages
6. Stage skills
7. Stack skills
8. Inventory: cited, existing, deferred
9. Files to write
10. Order of the work
11. Decisions
12. Done criteria per stage
13. Validation task
14. Acceptance criteria

## 1. Goal

One agent, `fullstack-solo`, owns a delivery from input to pull request: it
searches, plans, builds, tests and ships. It writes the production code
itself, loading the stack skills of each layer. Each stage that needs a
reader who did not write the work (search facts, gates, proofs, judgement)
is a skill that runs in a forked context (§ 6), not an agent.

Source of the old agents: `~/Workspaces/c/gabriel-melo/tc96-claude/home/agents/`
(old repository). Following the decision of 2026-12-19, every agent and skill
below is written from zero, lean, citing rule IDs (`KNOW-01`, `KNOW-03`); no
file, section or structure is copied from the old repository.

## 2. What the old repository had

| Old agent | Role | Lines | Cycle it owned |
| --- | --- | --- | --- |
| `planning-orchestrator` | input → specs, failing tests, plan in waves | 92 | search, plan, red proofs |
| `planning-lead` | briefing → epic documents, three gates | 154 | plan (market first, decisions, stories, gates) |
| `planning-gate` | read-only judge of the planning gates | 42 | plan gate |
| `fullstack-orchestrator` | planned epic → merged PRs, phases 0–12, lanes, waves | 503 | search (phase 0), build, test, judge, ship |
| `architect` | placement, contract, design gate | 111 | plan (design, contract) |
| `backend-builder` | phases 3–5 of one task | 213 | build backend |
| `frontend-builder` | phases 6–8 of one task | 240 | build client |
| `claim-challenger` | disproves claims, read-only | 50 | search, judgement |
| `frontend-audit`, `frontend-explore` | client audit, code lookup | 44, 30 | outside this delivery |

All of them are installed today as symlinks from `~/.claude/agents/` into the
old repository. This repository has none (`home/agents/` and
`plugins/tc96/agents/` hold only `.gitkeep`).

## 3. What fullstack-solo keeps, merges and drops

Keeps, from the old agents:

- Search before plan: deviations (spec name vs code name), ripple (suites
  outside the area that read what changes), proof environment, run
  conditions (`fullstack-orchestrator` phase 0, `planning-orchestrator` § 1).
- Capability first, market baseline second (`planning-lead` stage 2).
- One stop for the person's yes after the plan, with deviations, questions
  and defaults in one message.
- Contract before any route or screen; contract fixed after it is committed.
- Red proofs before the build, written in a context that never reads the
  production code.
- A fresh judge for every gate and every round; at most two fix rounds.
- Gaps found in the build never reopen the plan: recorded in the run folder
  (`docs/runs/<slug>/`) and in the PR body.
- Scoped checks, reported with time, files, tests, passed, failed, skipped.
- Ship through `git-ship` on haiku, with the evidence in the PR body.
- A `MEMORY.md` of mistakes and lessons, never project facts.

Merges: the roles of `architect`, `backend-builder`, `frontend-builder`,
`planning-gate` and `claim-challenger` become the solo agent's own work or
its stage skills (§ 6). No role stays an agent.

Drops, in the first version:

- Lanes, waves, worktrees per lane and `cherry-pick` integration: one story
  at a time, in the session's own worktree. Inference: most of the 503 lines
  of `fullstack-orchestrator` are coordination of parallel roles; a solo
  agent does not pay that cost.
- The run log with ten measures; kept: lead time, judge rounds, plan growth.
- The epic layer of `planning-lead` (briefing.md, epic.md, eight document
  kinds). The plan writes the project's own spec template
  (`templates/single/docs/specs/_template.md`,
  `templates/capability/docs/specs/__c__/_template.md`) plus a task list.
- Board issues for gaps (`board-gh`, `board-multica`).

## 4. What fullstack-solo never does

- **Storybook.** No story, no Storybook test, no Storybook server; `sb-writer`
  is not loaded.
- **A new interface from scratch.** A screen, component or layout is built
  from an existing one in the project, taken as the example, unless the spec
  or a project doc says how it must look. With no example and no instruction,
  the screen is a question at stop 1, never an invention.
- **The UI kit.** It composes the base components the project has; a missing
  one is an open item in the PR body.

## 5. The five stages

| # | Stage | Does | Skill | Ends with |
| --- | --- | --- | --- | --- |
| 1 | Search | shape, capability, what exists, deviations, ripple, proof environment, run conditions, the existing interface each screen will follow | `code-search`; negative claims through `claim-challenger` | `docs/runs/<slug>/search.md` |
| 2 | Plan | spec per behavior on the project template, shared decisions `D-n`, contract, placement tree, task list | `delivery-plan`, `elysia`, `zod`, `mono-write` | **stop 1**: one message, the person's yes; then `plan-gate` passes |
| 3 | Build | domain → persistence → server entry → client door → actions → screens, one task per commit | stack skills (§ 7) | every task committed, scoped checks green |
| 4 | Test | red proofs written right after stop 1 turned green; scoped suites, ripple suites, static checks | `proof-author` (after stop 1), `bun-test` | the run report of `TEST-*` |
| 5 | Ship | criteria, placement and code-rule judgement; fixes; PR | `build-judge` (fresh each round), then `git-ship` on haiku | PR opened |

### The run folder

Every run of a delivery keeps its files in the project, in
`docs/runs/<slug>/`, committed on the delivery's branch:

| File | Written in | Holds |
| --- | --- | --- |
| `search.md` | stage 1 | the facts of `code-search` with their sources |
| `tasks.md` | stage 2 | the task list: `Write paths`, `Done when`, order |
| `decisions.md` | stage 2 and after | the person's answers at stop 1 and during the run, `A-n` |
| `criteria.md` | stage 2 | the rows `build-judge` judges |
| `run.md` | every stage | the run line, the gaps found in the build, each verdict and round, lead time, judge rounds, plan growth |

The spec itself stays where the project template puts it (`docs/specs/`);
the run folder links to it and never copies it.

## 6. Stage skills

Each stage skill that needs independence runs in a forked context: its
frontmatter sets `context: fork`, so it starts with an empty context and sees
only the arguments the solo agent passes. The old plugin already used this
shape (`~/.claude/plugins/cache/tc96-claude/tc96/0.4.0/skills/doc-spec/SKILL.md`:
`context: fork`, `agent: doc-writer-deep`). A read-only skill lists only read
tools in `allowed-tools`.

| Skill | Status | Fork | Model · effort | Tools | Returns |
| --- | --- | --- | --- | --- | --- |
| `code-search` | new | yes | haiku · low | Read, Grep, Glob, read-only Bash | facts with `file:line`, deviations, ripple suites, proof environment, the existing screen and components each new screen follows |
| `claim-challenger` | new (replaces the old agent) | yes | opus · high | Read, Grep, Glob, read-only Bash | refuted, holds or unproven per claim, with the method |
| `delivery-plan` | new (replaces the old `spec-planning`) | no: the solo agent writes the plan | — | — | how the spec, `D-n`, task list (`Write paths`, `Done when`) and criteria file are written; the gate rows; a check script |
| `plan-gate` | new (replaces the old `planning-gate` agent) | yes | opus · medium | Read, Grep, Glob, read-only Bash | pass, fail or not checked per row of `delivery-plan`'s gate, one verdict |
| `proof-author` | new | yes | sonnet · medium | Read, Write, Edit, Grep, Glob, Bash | acceptance tests from the spec and the contract commit, and the red run; never reads production code |
| `build-judge` | new (judges the rows of the criteria file `delivery-plan` defines, so no separate `build-criteria`) | yes | sonnet · high | Read, Grep, Glob, read-only Bash, Skill | a verdict per criteria row, placement findings, code-rule findings through the review skills |
| `git-ship` | exists | run in a `general-purpose` subagent on haiku | haiku · medium | its own | the PR |

The gate rows live in `delivery-plan` (`KNOW-01`: one home); `plan-gate`
cites them and never restates them.

## 7. Stack skills

| Layer | Skills (all exist) |
| --- | --- |
| Contract and HTTP | `elysia` (routes, schemas, errors, Eden), `zod`, `drizzle-zod`; `SCH-*` |
| Monorepo vertical | `mono-write`, `mono-review` |
| Persistence | `drizzle-schema`, `drizzle-query`, `drizzle-transaction` |
| Client | `tanstack-query`, `tanstack-router`, `react`, `react-form`, `react-performance` |
| Tests | `bun-test`; `TEST-*` |
| Review in stage 5 | `mono-review`, `react-review`, `tanstack-review`, and the review mode of `elysia`, `zod`, `drizzle-*` |

`sb-writer` is not used (§ 4). No `http-contract` skill is written: `elysia`
and the `SCH` foundation hold the HTTP contract.

## 8. Inventory: cited, existing, deferred

| Name (cited by the old agents) | Action |
| --- | --- |
| `spec-planning` | written from zero as `delivery-plan` |
| `build-criteria` | the criteria file is defined by `delivery-plan` and judged by `build-judge` |
| `planning-gate`, `claim-challenger`, `code-search` | written as skills |
| `schema-write`, `http-contract`, `http-review` | covered by `elysia` + `SCH` |
| `drizzle`, `drizzle-mutation`, `drizzle-review` | covered by `drizzle-schema`, `drizzle-transaction` and review modes |
| `elysia-build`, `elysia-schema`, `elysia-eden` | covered by `elysia` |
| `react-developer`, `react-hook` | covered by `react` |
| `feature-scaffold`, `feature-architecture` | monorepo: `mono-write`; single app: § 11 |
| `test-management` | covered by `TEST` foundation, `bun-test` and the project's `TESTING.md` |
| `storybook-stories` | out of scope (§ 4) |
| `tailwind-build`, `board-gh`, `board-multica` | not now |
| `qa-test-builder`, `ui-ux-designer`, `docs-search`, `factory-verifier` | not now |
| `postgres-rls`, `tanstack-start`, `browser-storage`, `frontend-reliability` | not now; the solo agent cites `DF-*`, the project's `STORAGE.md` and `RELIABILITY.md` |

## 9. Files to write

| File | Kind |
| --- | --- |
| `plugins/tc96/agents/fullstack-solo.md` | main agent, under 200 lines |
| `plugins/tc96/skills/code-search/` | stage skill |
| `plugins/tc96/skills/claim-challenger/` | stage skill |
| `plugins/tc96/skills/delivery-plan/` (`SKILL.md`, `references/gates.md`, `scripts/check_plan.py`) | stage skill |
| `plugins/tc96/skills/plan-gate/` | stage skill |
| `plugins/tc96/skills/proof-author/` | stage skill |
| `plugins/tc96/skills/build-judge/` | stage skill |
| `evals/` in each new skill (README § Skills) | trigger and behavior cases |
| `templates/base/docs/runs/README.md` | map of the run folder: what each file of § 5 holds |
| `plugins/tc96/docs/README.md` | the layout tree names `docs/runs/` (README § Templates) |
| `tests/consumers/*` | rebuilt with `tests/smoke.sh --update` |
| `plugins/tc96/.claude-plugin/plugin.json`, `CHANGELOG.md` | minor bump, one entry |

Each file declares `rules:` with major ranges (`KNOW-03`), and each
description follows `WRITE-09`.

## 10. Order of the work

0. The run folder in the templates, the docs index and the rebuilt
   consumers: the stage skills write there.
1. `code-search` and `claim-challenger`: read-only, no dependency.
2. `delivery-plan` and `plan-gate`: the gate rows are in the first, so they
   ship together.
3. `proof-author` and `build-judge`.
4. `fullstack-solo`, citing all of the above.
5. `bin/validate.sh`, then one dry run on a consumer (`tests/consumers/single`)
   with a small feature over an existing screen, reported with lead time,
   judge rounds and plan growth.

Steps 1 to 3 touch separate folders and can run in parallel.

## 11. Decisions

Decided by the owner on 2026-12-20:

- Stage helpers are skills, not agents; `git-ship` is reused.
- `elysia` holds the HTTP contract; no `http-contract` skill.
- Out of scope: Storybook and new interfaces from scratch (§ 4).
- Not now: `tailwind-build`, `board-gh`, `qa-test-builder`, `ui-ux-designer`,
  `docs-search`, `factory-verifier`, `postgres-rls`, `tanstack-start`,
  `browser-storage`, `frontend-reliability`.
- The run folder is `docs/runs/<slug>/` in the project (§ 5).

Inference, from the list above (every role became a skill): the solo agent
writes the production code itself; `backend-builder` and `frontend-builder`
are not recreated.

Open:

1. **Merge.** Proposed: `git-ship` opens the PR and the person merges.
2. **Single-app placement.** A placement skill for single apps, or the
   `ARCH` foundation and the project's `ARCHITECTURE.md` alone.

## 12. Done criteria per stage

A stage of § 10 is done, and the next one starts, only when every row of
its table holds, each checked by a command or by reading the file.

Every skill written in stages 1 to 3 passes these common rows:

| # | Row | Checked by |
| --- | --- | --- |
| S1 | Folder name equals `name`; `description` is under 1,024 characters, in the third person, with "Use when" and "Not for" (`WRITE-09`) | `bin/validate.sh`, reading the frontmatter |
| S2 | `SKILL.md` under 200 lines; long material in `references/`, one level deep | `wc -l` |
| S3 | `rules:` lists each cited prefix with a major range; every cited ID is defined somewhere | `bin/validate.sh` |
| S4 | A skill of § 6 marked "fork" sets `context: fork`, `agent`, `model`, `effort` and `allowed-tools` as § 6 gives them; a read-only one has no write tool | reading the frontmatter |
| S5 | `evals/trigger-queries.json` with at least 6 queries that trigger and 4 that do not | `jq` |
| S6 | No line of 60 characters or more is shared with the old repository's agents or skills | `grep -Fxf` against the old files |
| S7 | The skill states its input, its steps and the exact shape it returns | reading the body |

Stage rows:

| Stage | Done when |
| --- | --- |
| 0 | `templates/base/docs/runs/README.md` exists and names the five files of § 5; `plugins/tc96/docs/README.md` lists `runs/`; `tests/smoke.sh --update` was run and both consumers have `docs/runs/README.md`; `bin/validate.sh` passes |
| 1 | S1–S7 for `code-search` and `claim-challenger`; `code-search` returns the existing screen and components a new screen follows; `claim-challenger` asks two independent searches for a negative claim |
| 2 | S1–S7 for `delivery-plan` and `plan-gate`; `delivery-plan` defines the spec, `tasks.md`, `decisions.md` and `criteria.md` shapes and the gate rows under its own prefix; `plan-gate` cites those rows and restates none; the check script runs on a sample folder |
| 3 | S1–S7 for `proof-author` and `build-judge`; `proof-author` reads only the spec, the contract commit and the test docs, never production code; `build-judge` returns a verdict per row of `criteria.md` and loads the review skills of § 7 |
| 4 | `fullstack-solo.md` under 200 lines; every skill it names exists in `plugins/tc96/skills/`; it names no Storybook skill; it carries § 4; `bin/validate.sh` passes |
| 5 | Plugin version bumped with one `CHANGELOG.md` entry; the validation task of § 13 exists and its starting tests pass |

## 13. Validation task

One small case to run `fullstack-solo` against, again after each change to the
agent: `plugins/tc96/bench-evals/solo-complete-task/`. A Bun project with a
`tasks` domain, a repository port and an in-memory repository, and one
use-case already built with its test. The request adds a second use-case
("complete a task", refused when the task does not exist or is already
completed) with unit tests on the in-memory repository. No database, no HTTP,
no screen.

## 14. Acceptance criteria

- Every file of § 9 exists, and `bin/validate.sh` passes.
- No rule text is copied from the old repository; every rule is cited by ID
  (`KNOW-01`).
- Every skill cited by `fullstack-solo` exists in this repository, or is
  listed in § 8 with what it uses instead.
- `fullstack-solo` loads no Storybook skill and has no step that designs a
  screen without an example or an instruction.
- The dry run of § 10 step 5 goes from input to an open PR with a fresh judge
  per round and a green scoped run.
