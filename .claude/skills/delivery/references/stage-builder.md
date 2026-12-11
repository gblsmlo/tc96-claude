# Stage 2: Builder

The Builder turns the approved contract into four things: a test plan, a design, tasks and code with its tests. It asks the person nothing, unless an approved row cannot be delivered as written.

It starts from `plan.md` with an approved `## Contract`. When the contract is not approved, or `## Context` does not say where the test plan lives, the work goes back to stage 1.

The order below is the one that usually works, because each part feeds the next: the test plan says what must be proven, the design says how it will be built and proven, the tasks split the design, and the code follows the tasks. A small delivery may fold parts together. What stays fixed is that the tests are written from the contract by an agent that never sees the new code (`FAC-12`).

## A branch of its own

The code goes to a branch and a worktree made for this delivery (`FAC-06`):

```bash
bash <this skill>/scripts/worktree.sh <board_id> <default branch>
```

It creates `.claude/worktrees/<board_id>` on the branch `<board_id>`. The session's working directory must be the target repository; a session opened elsewhere stops and tells the person where to open it.

## The test plan

A good test plan lets someone who never saw the code say what must be true when the delivery is done. It is the project's record: it lives in `test-cases/` and is committed.

`qa-test-builder` writes it with `test-management`, from `## Contract` and the place `## Context` names:

- at least one scenario for each contract row, plus the error, the limit and the security rule the row implies;
- for a bug, a regression scenario for the reproduction row, at the lowest level that shows the failure;
- each scenario with a stable ID, the row it comes from, its type, its level (unit, integration or e2e) and its priority;
- in the format the repository's `test-cases/` already uses.

It is committed alone: `test(<area>): add the test plan for <feature>`.

The test plan owns each scenario's level. When the `architect` thinks a level is wrong, that is a claim to challenge, not a second opinion written into the design.

Check that the plan and the contract cover each other:

```bash
bash <this skill>/scripts/coverage.sh .specs/<board_id>/plan.md test-cases/<area>/<feature>.md
```

It prints each contract row with no scenario and each scenario that cites no row. A gap goes back to `qa-test-builder`. A row no scenario can prove cannot be delivered as written: see `## When a row cannot be delivered`.

## The design

A good `## Design` lets a builder write its part without making a decision that belongs to someone else, and lets a reviewer say later whether the build kept it.

The `architect` writes it from `## Context`, `## What exists`, `## Contract` and the test plan. It never gets a search report (`FAC-16`); it opens code only to check at its source a fact the design rests on, and a fact that does not hold comes back as a claim.

It covers, as far as the delivery needs:

- the capability, and the model as it is and as it will be;
- the flow, from entry points to exit points;
- where each new thing lives, and what becomes public;
- who writes where: one agent per path, so no two builders meet in a file;
- the code contract: the files the others code against, and what each exports;
- the indicators: each risk with what to measure, the command and the target;
- the tradeoffs accepted, and what stays open.

When the delivery changes a contract or crosses workspaces, `## Design` is the spec: it states the shapes, the errors and the invariants a consumer codes against, and no other spec is written. When the delivery is a story or a feature the issue did not state well, `doc-writer` writes that document from `## Contract`, `## Design` and the test plan, as a draft beside `plan.md`.

The code contract is committed alone, before any builder starts: `feat(<domain>): add the <feature> contract`. The QA's worktree is cut from that commit, so the QA has the contract and nothing a builder writes. A delivery with no contract in code, such as a command whose contract is its questions and flags, cuts the QA's worktree from the test plan's commit.

Things that go wrong:

- **Designing what was not asked.** A deviation or a debt item enters the design only when a contract row includes it.
- **Two builders, one file.** A path with two owners ends in a conflict at the join.
- **An indicator with no command.** What cannot be measured is not an indicator.

## The tasks

Good tasks are small, name one agent each, and say which scenarios they close.

The `architect` writes `## Tasks` with the design, from who writes where: each task with a short id, a title that starts with a verb, its "done when", the scenario IDs it closes, its agent, its write paths and the tasks it depends on. The checks of stage 3 (tests, type check, lint, the browser proof, the indicators) are tasks too.

## Before building

`claim-challenger` tries to disprove what the design stands on: each fact about the code it rests on, that each indicator's command measures what it says, and each level the `architect` disagrees with. What is disproved is corrected. A level change that holds goes into the QA's brief. An unproven claim that touches a contract row means the row cannot be delivered as written; any other becomes a premise with its risk under the design's open points.

Whether every row has a scenario and whether each "done when" can be checked were settled earlier, by the coverage script and by stage 1. They are not challenged again.

## The board

After the design and the tasks exist, the board shows the plan of work:

- the issue's body gains the story and, next to each "done when", the scenario IDs that prove it; the rest of the body stays as stage 1 left it;
- one sub-issue per task, or one per phase with `--subissues phase`, each with the task's "done when" and the scenarios it closes;
- a `## Progress` section in the issue's body, with one checkbox per task;
- the same tasks in `run.md`'s `## Tasks`, with the sub-issue, the status and the evidence of each: `board-sync` mirrors that table and nothing else.

A sub-issue's title is for a person. It says what exists when the sub-issue closes, not the work the agent does:

| Not this | This |
| --- | --- |
| `P2·T5 Show the search trigger in the shell header` | `Search button in the top bar of every workspace page` |
| `T1 Write the acceptance tests` | `Tests that prove each search rule` |

Read each write back before the next one. On Multica, a finished stage wakes an agent assignee, so pass `--stage` only when the assignee is a person.

## Building

The builders and the QA work at the same time, each fresh, each in its own place:

```bash
bash <this skill>/scripts/qa-worktree.sh <board_id> <contract commit>
```

| Agent | Gets | Writes |
| --- | --- | --- |
| `backend-builder` | its tasks, `## Design`, the check commands | the domain outside the contract files, stores and tables, provider clients, the api |
| `frontend-builder` | its tasks, `## Design`, the check commands | client routes, features and Hooks |
| `frontend-ui-builder` | the base components the design lists | the UI folder |
| `qa-test-builder` | `## Contract`, the test plan, the code contract and the public surface from `## Design`, how the browser tests run, and its worktree's path | acceptance tests named after their scenarios, on the branch `<board_id>-qa` |

- Leave out an agent whose layer the design does not touch.
- The QA's brief carries copied sections, never `plan.md` itself, a task, a diff or a builder's branch (`FAC-12`). Do not start it with `isolation: "worktree"`: that worktree is cut from the default branch, which does not hold the contract commit.
- A builder commits once per task, after its own type check, lint and tests. A task is not done when its diff leaves its write paths, touches a contract file, an acceptance test or `test-cases/`, or adds a public export the design does not list.
- A task goes to `in_progress` when its agent starts and to `in_review` when the agent names its commit. `board-sync` runs once, when everyone has finished.

## When a row cannot be delivered

An agent that cannot do its part by the design stops and says so.

- **The contract rows still hold.** A write path, a public export, a placement or a code contract has to change, and every row keeps its delivery and its "done when". The `architect` decides by the design, records the change with its reason, and the build goes on.
- **A row cannot be delivered as written.** The code does not allow it, its "done when" cannot be checked, a premise of stage 1 does not hold, a contract consumed outside the delivery would break, or a version changes. This is the person's: one signed comment on the card and the same in the chat, with the row, the evidence and a proposal. The build waits.

On the person's answer, the row changes in `## Contract` with their words, and the test plan, the design and the tasks are redone for that row only. Every such change is written to `run.md`'s `## Changes after stop 1`, and makes the pull request a draft for human review in stage 4.
