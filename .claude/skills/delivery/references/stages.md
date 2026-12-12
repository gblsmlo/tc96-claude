# The four stage skills

A delivery is four skills, each run by the person in a session of its own, in order. The only bridge between them is the run folder and git: no stage reads another stage's conversation, and no stage relies on a previous stage having run in the same session.

| Order | Skill | Starts from | Ends with |
| --- | --- | --- | --- |
| 1 | `delivery-1-search` | the issue's link or id | stop 1: the person approves `## Contract` |
| 2 | `delivery-2-plan` | Search's exit check passing | test plan and code contract committed, design, tasks, sub-issues |
| 3 | `delivery-3-build` | Plan's exit check passing | one commit per task, the QA's commit |
| 4 | `delivery-4-verify` | Build's exit check passing | the pull request (stop 2), then the merge on the person's request and the cleanup |

The `delivery-plan` agent (the Search's claim challenger) keeps its name; the stage skill is `delivery-2-plan`.

## The run folder

`<repo>/.specs/<board_id>/`, outside git. Each file or section has one writer; every other stage only reads it.

| File, section | Writer | Readers |
| --- | --- | --- |
| `plan.md` `## Context`, `## What exists`, `## Contract` | 1 Search | 2, 3, 4 |
| `plan.md` `## Design`, `## Tasks`; `design/` | 2 Plan | 3, 4 |
| `verification.md` `## Search` | 1 Search | 2, 4 |
| `verification.md` `## Plan` | 2 Plan | 4 |
| `verification.md` `## Verifier` | 4 Verify (`factory-verifier`) | — |
| `proofs.md` | 4 Verify | — |
| `run.md` `## <Stage>` | that stage | the same stage when resumed |
| `run.md` `## Tasks` (table) | 2 Plan creates it; 3 and 4 update the status and evidence columns of their own tasks | `board-sync` |
| `run.md` `## Changes after stop 1` | any stage, only with the person's words | 4 Verify (review trigger) |
| `scorecard.md` `## <Stage>` | that stage | the person, the next stages' entry checks |

### The `## Tasks` tables

Plan writes both, with these columns in this order; Build, Verify and their scripts read them by header name.

- `plan.md` `## Tasks`: `| Task | Child | Title | Done when | Rows | Scenarios | Agent | Write paths | Depends on |`
- `run.md` `## Tasks`: `| Task | Child | Sub-issue | Agent | Status | Evidence |`

`Agent` is the agent that writes the task (`backend-builder`, `frontend-builder`, `ui-ux-designer`, `qa-test-builder`), or `check` for a check of the Verify stage (tests, type check, lint, the browser proof, an indicator). Build owns the builder and QA rows; Verify owns the `check` rows. `Status` is `todo`, `in_progress`, `in_review`, `blocked` or `done`; `Evidence` holds the commit hash, or the `proofs.md` entry of a check.

### The approval

`## Contract` opens with `Approved: <ISO date> — "<the person's words>"` only once the person approved it. Before that the line is `Approved: pending`, and Search's exit check fails on it.

`verification.md` ids run across the file (`V1`…`Vn`). `delivery-1-search`'s `run-folder.sh` creates the file with the three headings `## Search`, `## Plan`, `## Verifier`.

Git: 2 Plan creates the worktree `.claude/worktrees/<board_id>` on the branch `<board_id>`; 3 Build creates `.claude/worktrees/<board_id>-qa` on `<board_id>-qa`; 4 Verify joins them and, after the merge, removes both.

## One session per stage

- `run.md` gets one `## <Stage>` section per stage, opening with `Session: <id>`. A stage resumes only in its own session; a different id names the recorded one and stops, unless the person says to take it over.
- A stage never edits what another stage wrote. When its input is missing or wrong, it stops, writes `Result: returned to <stage>` with the reason in its scorecard section, and tells the person which skill to run again. The earlier stage, run again, revises only what the return names and records the round.

## Entry and exit checks

Each skill has two scripts of its own, run from the repository root:

- `scripts/entry-check.sh <board_id>`: checks the files and commits the stage needs, by reading them; prints one `ok:` or `missing:` line per check; exit 0 when all hold, 1 otherwise. A skill never calls another skill's script.
- `scripts/exit-check.sh <board_id>`: checks the stage's own output the same way. The stage is done only when it exits 0.

The next stage's entry check repeats what it needs of the previous exit check, so each stage can be judged and started on its own.

## scorecard.md

One section per stage, written when the stage ends (done, failed or returned), replaced whole on a rerun with the round number raised:

```markdown
## Search

- Result: pass | fail | returned to <stage> — <reason>
- Round: 1
- Session: <id> · <start ISO date> → <end ISO date>
- Indicators:
  - <name>: <value> (target <target>) — ok | off
```

The indicators each stage records:

| Stage | Indicator | Target (proposed default) |
| --- | --- | --- |
| Search | facts in `## What exists` with a `V` id / all facts | all |
| Search | challenged facts: held / refuted / unproven | refuted ≤ 1 in 5 |
| Search | questions asked at stop 1 | ≤ 5 |
| Search | approval rounds | 1 |
| Plan | `coverage.sh` clean on the first run | yes |
| Plan | contract rows with no task | 0 |
| Plan | paths with two owners | 0 |
| Plan | design claims: held / refuted / unproven | refuted 0 after correction |
| Plan | returns to Search | 0 |
| Build | tasks accepted on the first delivery / all tasks | all |
| Build | commits outside their write paths | 0 |
| Build | rows that cannot be delivered as written | 0 |
| Build | returns to Plan | 0 |
| Verify | junction green on the first run | yes |
| Verify | red tests: wrong test / wrong code | 0 / 0 |
| Verify | findings raised / held after challenge | held 0 at ship |
| Verify | gate rounds | 1 |
| Verify | `factory-verifier` verdict | pass |
| Verify | contract changes after stop 1 | 0 |
| Verify | pull request | ready |

A target is a proposed default until the repository has ten runs; the person changes it, and the change is written to `run.md` with their words.
