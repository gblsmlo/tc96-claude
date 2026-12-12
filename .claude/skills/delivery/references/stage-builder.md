# Stage 3: Builder

The Builder turns the plan into code and acceptance tests, on the delivery's branch. It asks the person nothing, unless an approved row cannot be delivered as written.

It starts from stage 2, Plan: the test plan and the code contract committed on the branch `<board_id>`, `design/` and `## Tasks` in `plan.md`, and the sub-issues on the board. When any of them is missing, the work goes back to stage 2.

With child features, the builders take the tasks child by child, in the order of `## Tasks`: a child starts when the children it depends on have their tasks done. Two children with no dependency between them build at the same time, when they share no write path.

## Building

The builders and the QA work at the same time, each fresh, each in its own place:

```bash
bash <this skill>/scripts/qa-worktree.sh <board_id> <contract commit>
```

| Agent | Gets | Writes |
| --- | --- | --- |
| `backend-builder` | its tasks, `design/shared.md` and the fragment of its task's child, the check commands | the domain outside the contract files, stores and tables, provider clients, the api |
| `frontend-builder` | its tasks, `design/shared.md` and the fragment of its task's child, the check commands | client routes, features and Hooks |
| `frontend-ui-builder` | the base components the design lists | the UI folder |
| `qa-test-builder` | `## Contract`, the test plan, the code contract and the public surface from `design/`, how the browser tests run, and its worktree's path | acceptance tests named after their scenarios, on the branch `<board_id>-qa` |

- Leave out an agent whose layer the design does not touch.
- The QA's brief carries copied sections, never `plan.md` itself, a task, a diff or a builder's branch (`FAC-12`). Do not start it with `isolation: "worktree"`: that worktree is cut from the default branch, which does not hold the contract commit.
- A builder commits once per task, after its own type check, lint and tests. A task is not done when its diff leaves its write paths, touches a contract file, an acceptance test or `test-cases/`, or adds a public export the design does not list.
- A task goes to `in_progress` when its agent starts and to `in_review` when the agent names its commit. A child feature's sub-issue goes to `in_review` when all its tasks are. `board-sync` runs once, when everyone has finished.

## When a row cannot be delivered

An agent that cannot do its part by the design stops and says so. The same holds for a gap found in stage 2.

- **The contract rows still hold.** A write path, a public export, a placement or a code contract has to change, and every row keeps its delivery and its "done when". The `architect` decides by the design, records the change with its reason, and the build goes on.
- **A row cannot be delivered as written.** The code does not allow it, its "done when" cannot be checked, a premise of stage 1 does not hold, a contract consumed outside the delivery would break, or a version changes. This is the person's: one signed comment on the card and the same in the chat, with the row, the evidence and a proposal. The build waits.

On the person's answer, the row changes in `## Contract` with their words, and the test plan, the design and the tasks are redone for that row only. Every such change is written to `run.md`'s `## Changes after stop 1`, and makes the pull request a draft for human review after stage 4, Verifier.
