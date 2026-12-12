# Stage 3: Builder

The Builder turns the plan into code and acceptance tests, on the delivery's branch. It asks the person nothing, unless an approved row cannot be delivered as written.

Its input is the board: one task issue per piece of work, a task or a bug, each under its child feature. A task issue carries what to build, its "done when", the scenarios it closes, its agent, its write paths and the tasks it depends on; its child feature's issue carries the design fragment. Stage 2, Plan, left the test plan and the code contract committed on the branch `<board_id>`.

This stage never edits Plan's or Search's output. When a task issue lacks one of these parts, a `design/` fragment is missing or wrong, or the branch lacks the commits, the stage stops and returns to `delivery-2-plan` (`SKILL.md`, `## Starting`); the earlier stage, run again, revises only what the return names.

## Who builds

| Agent | Gets | Writes |
| --- | --- | --- |
| `backend-builder` | one task issue, its child's design fragment, `### Code contract` of `design/shared.md`, the worktree | the domain outside the contract files, stores and tables, provider clients, the api |
| `frontend-builder` | the same | client routes, features, Hooks and server functions |
| `ui-ux-designer` | one task issue that lists base components, its child's design fragment, the worktree | the UI kit folder and its stories |
| `qa-test-builder` | `## Contract`, the test plan, `### Code contract` and the public surface from `design/`, how the browser tests run, and its worktree's path | acceptance tests named after their scenarios, and the test plan's proof column, on the branch `<board_id>-qa` |

- Leave out an agent whose layer no task names.
- A builder never gets `plan.md`, another task, or another agent's report.

## One task at a time

Each builder task goes to a fresh agent of its own, in the order of `## Tasks`: a task starts when every task it depends on has its commit. The builders work one at a time in the delivery's worktree `<board_id>`, since they share its index and its `git diff`. A `ui-ux-designer` task runs before the screen tasks that compose its components.

- The brief is the task issue's text and the files above. It says to run the check that proves the task's "done when", to commit the task alone, staged by path, with a Conventional Commits message that names the task issue, and to return the commit with each command it ran and its output.
- A task is done when its agent names its commit and that commit stays inside its write paths, touches no contract file, acceptance test or `test-cases/`, and adds no public export the design does not list. Otherwise it goes back to the same agent once, then to `## When a row cannot be delivered`.
- A task goes to `in_progress` when its agent starts and to `in_review` when it is done, in `run.md`'s `## Tasks` (its Status column) with the commit as evidence (its Evidence column). A child feature goes to `in_review` when all its tasks are. Only those two columns of the stage's own tasks are edited.

## The QA, alongside

Before the QA starts, check that every name `### Code contract` says a consumer codes against exists at the contract commit (`git show <contract commit>:<file>`). A missing one is a return to `delivery-2-plan`. Then:

```bash
bash <this skill>/scripts/qa-worktree.sh <board_id> <contract commit>
```

- The QA is dispatched once, with every scenario of the test plan, and works while the builders do. The QA tasks of `## Tasks` show its work on the board; they are not separate dispatches, and their dependencies do not apply. Each goes to `in_review` when the QA names its commit.
- The QA's brief carries copied sections, never `plan.md` itself, a task issue, a diff or a builder's branch (`FAC-12`). Do not start it with `isolation: "worktree"`: that worktree is cut from the default branch, which does not hold the contract commit.

## When a row cannot be delivered

An agent that cannot do its part by the design stops and says so.

- **A flaw in Plan's output** (a write path, a public export, a placement or a code contract has to change, a task lacks a part): a return to `delivery-2-plan`, which revises it and records the round.
- **A row cannot be delivered as written.** The code does not allow it, its "done when" cannot be checked, a premise of stage 1 does not hold, a contract consumed outside the delivery would break, or a version changes. This is the person's: one signed comment on the card and the same in the chat, with the row, the evidence and a proposal. The build waits.

On the person's answer, the change is written to `run.md`'s `## Changes after stop 1` with their words, and `delivery-1-search` and `delivery-2-plan` are run again for that row only; this stage resumes after. Every such change makes the pull request a draft for human review.

## Done

The stage is done when every builder task has its commit on `<board_id>` and is `in_review`, the QA's commit is on `<board_id>-qa`, no agent is running, `board-sync` ran, `run.md` has `## Build`, `scorecard.md` has `## Build`, and `scripts/exit-check.sh` exits 0. Then the person starts `delivery-4-verify`.
