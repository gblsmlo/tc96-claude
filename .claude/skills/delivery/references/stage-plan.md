# Stage 2: Plan

The Plan turns the approved contract into a test plan, a design and tasks, and shows that plan on the board: one sub-issue per child feature, and one sub-issue per task under the child it serves. No production code is written here. It asks the person nothing, unless an approved row cannot be delivered as written.

It starts from `plan.md` with an approved `## Contract`. When the contract is not approved, or `## Context` does not say where the test plan lives, the work goes back to stage 1, Search.

The order below is the one that usually works, because each part feeds the next: the test plan says what must be proven, the design says how it will be built and proven, and the tasks split the design. A small delivery may fold parts together. What stays fixed is that the tests are written from the contract by an agent that never sees the new code (`FAC-12`).

## A branch of its own

The plan's commits and the code go to a branch and a worktree made for this delivery (`FAC-06`):

```bash
bash <this skill>/scripts/worktree.sh <board_id> <default branch>
```

It creates `.claude/worktrees/<board_id>` on the branch `<board_id>`. The session's working directory must be the target repository; a session opened elsewhere stops and tells the person where to open it.

## test-plan

A good test plan lets someone who never saw the code say what must be true when the delivery is done, and how each statement will be proven. It is the project's record: it lives in `test-cases/` and is committed.

`qa-test-builder` writes it with the `test-plan` skill, from `## Contract`, the issue number and the place `## Context` names. The skill runs three passes:

1. **Structure** (`test-management`): at least one scenario per contract row, each with a stable ID and its origin in an Origin (or Origem) column, `#<issue> R<n>`, in the format the repository's `test-cases/` already uses; for a feature with child features, the scenarios grouped by child, as the contract groups its rows.
2. **Risk**: the riskiest scenarios first, a failure path per feature, both sides of each limit, the security rule each row implies, and the edge-case checklist; for a bug, a regression scenario for the reproduction row.
3. **Proof**: each scenario's level (unit, integration or e2e, the lowest that proves the rule) and, in the gaps section, the test file that will prove it.

It is committed alone: `test(<area>): add the test plan for <feature>`.

The test plan owns each scenario's level. When the `architect` thinks a level is wrong, that is a claim to challenge, not a second opinion written into the design.

Check that the plan and the contract cover each other:

```bash
bash <this skill>/scripts/coverage.sh .specs/<board_id>/plan.md test-cases/<area>/<feature>.md
```

It prints each contract row with no scenario and each scenario that cites no row; a scenario whose origin is `—` (older than the column) or `proposed` is not counted. A gap goes back to `qa-test-builder`. A row no scenario can prove cannot be delivered as written: see `## When a row cannot be delivered` in `stage-builder.md`.

## The design

A good `## Design` lets a builder write its part without making a decision that belongs to someone else, and lets a reviewer say later whether the build kept it.

The `architect` writes it from `## Context`, `## What exists`, `## Contract` and the test plan. It never gets a search report (`FAC-16`); it opens code only to check at its source a fact the design rests on, and a fact that does not hold comes back as a claim.

It covers, as far as the delivery needs:

- the capability, and the model as it is and as it will be;
- the flow, from entry points to exit points;
- where each new thing lives, as one folders-and-files tree built with `feature-scaffold`, and what becomes public;
- who writes where: one agent per path, so no two builders meet in a file;
- the code contract: the files the others code against, and what each exports;
- the indicators: each risk with what to measure, the command and the target;
- the tradeoffs accepted, and what stays open.

For a feature with child features, what the children share (the capability, the code contract they all code against, the shared tables) is written once, and each child gets its own `### <id> <name>` block: its flow, its placement with the part of the folders-and-files tree its tasks write, its public surface and its indicators. The shared part goes to `design/shared.md` and each child's block to `design/<id>.md`, beside `plan.md`; a fragment is what its sub-issue carries, copied whole, so it never points to a section of `design/shared.md`, which the sub-issue cannot open.

When the delivery changes a contract or crosses workspaces, `## Design` is the spec: it states the shapes, the errors and the invariants a consumer codes against, and no other spec is written. When the delivery is a story or a feature the issue did not state well, `doc-writer` writes that document from `## Contract`, `## Design` and the test plan, as a draft beside `plan.md`.

The code contract is committed alone, before any builder starts: `feat(<domain>): add the <feature> contract`. The QA's worktree is cut from that commit, so the QA has the contract and nothing a builder writes. A delivery with no contract in code, such as a command whose contract is its questions and flags, cuts the QA's worktree from the test plan's commit.

Things that go wrong:

- **Designing what was not asked.** A deviation or a debt item enters the design only when a contract row includes it.
- **Two builders, one file.** A path with two owners ends in a conflict at the join.
- **An indicator with no command.** What cannot be measured is not an indicator.
- **A child feature the contract does not have.** The design splits the work by the contract's children; a new child is a change to the contract, and goes to the person.

## The tasks

Good tasks are small, name one agent each, and say which scenarios they close.

The `architect` writes `## Tasks` with the design, from who writes where: each task with a short id, a title that starts with a verb, its "done when", the scenario IDs it closes, its agent, its write paths and the tasks it depends on. For a feature with child features, each task belongs to exactly one child, the one whose rows its scenarios prove, and the tasks are grouped by child in the contract's order; work every child needs (the shared code contract, a shared table) goes to the first child that needs it, and the others depend on that task. The checks of stage 4, Verifier (tests, type check, lint, the browser proof, the indicators) are tasks too, under the parent.

## Before building

`claim-challenger` tries to disprove what the design stands on: each fact about the code it rests on, that each indicator's command measures what it says, and each level the `architect` disagrees with. Each claim and its result go to `verification.md`'s `## Plan` with the next id, and `## Design` cites that id next to the sentence it supports. What is disproved is corrected. A level change that holds goes into the QA's brief. An unproven claim that touches a contract row means the row cannot be delivered as written; any other becomes a premise with its risk under the design's open points.

Whether every row has a scenario and whether each "done when" can be checked were settled earlier, by the coverage script and by stage 1. They are not challenged again.

## The board

After the design and the tasks exist, the board shows the plan of work. The sub-issues depend on the kind of the issue:

| Kind | Under the issue | Under each child feature |
| --- | --- | --- |
| feature with child features | one sub-issue per child feature, and the check tasks | one sub-issue per task of that child |
| feature without children, task, bug | one sub-issue per task, or one per phase with `--subissues phase` | — |

- **The issue's body** gains the story and, next to each "done when", the scenario IDs that prove it; the rest of the body stays as stage 1 left it. With child features it also gains a `## Split` table: each child, its sub-issue, the children it depends on and its status.
- **A child feature's sub-issue** carries that child's contract rows with the scenario IDs that prove each, its fragment `design/<id>.md`, copied whole under `## Design`, `Depends on` with the sub-issues of the children it needs, and a `## Progress` section with one checkbox per task. It links to the parent issue; it never repeats what the parent holds for every child.
- **A task's sub-issue** carries the task's "done when", the scenarios it closes, its agent, its write paths and the tasks it depends on, under the child feature it belongs to. It is the builder's input in stage 3.
- **The issue's `## Progress` section** has one heading per child feature, or per phase, and one checkbox per task.
- **`run.md`'s `## Tasks`** holds the same tasks, each with its child feature, its sub-issue, its status and its evidence: `board-sync` mirrors that table and nothing else.

A sub-issue's title is for a person. It says what exists when the sub-issue closes, not the work the agent does:

| Not this | This |
| --- | --- |
| `F2 Implement login` | `Sign in with email and password` |
| `P2·T5 Show the search trigger in the shell header` | `Search button in the top bar of every workspace page` |
| `T1 Write the acceptance tests` | `Tests that prove each search rule` |

Read each write back before the next one. On Multica, a finished stage wakes an agent assignee, so pass `--stage` only when the assignee is a person.

## Done

The stage is done when the test plan and the code contract are committed on the delivery's branch, `design/` and `## Tasks` exist, every contract row has a scenario and a task, and the board shows the sub-issues. Then stage 3, Builder, starts. There is no stop between them: the approval at stop 1 covers both (`FAC-03`).
