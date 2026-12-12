---
name: delivery
description: Use when the person asks where a tc96 delivery stands or how to start one — "/tc96:delivery ST-67", "how is ST-67 going", "which stage is next", "run the factory on this issue", or a Multica or GitHub issue link with nothing else. The entry point and status board of the tc96 delivery, which is four skills run in order, each in a session of its own — delivery-1-search (facts and a contract the person approves), delivery-2-plan (test plan, design, tasks, sub-issues), delivery-3-build (code and acceptance tests) and delivery-4-verify (checks, reviews, the pull request and, on request, the merge). Reads the run folder's scorecard.md and says, per stage, whether it passed, failed or was returned, which indicators are off target, and which skill to run next in a new session. Runs no stage itself and writes nothing. Not for doing a stage's work (run that stage's skill), a single change that needs no board issue (ask a builder directly), writing only a document (doc-writer, doc-writer-deep), or registering issues without delivering them (board-multica, board-gh).
argument-hint: "<Multica or GitHub issue link, or its id: ST-67, owner/repo#12, #12>"
when_to_use: "Invoke it from a session whose working directory is the target repository, with the issue link or id, to see where the delivery stands and which stage skill to run next. It only reads; each stage runs in a session of its own."
allowed-tools:
  - "Read"
  - "Glob"
  - "Grep"
  - "Bash(git rev-parse*)"
  - "Bash(git branch --list*)"
  - "Bash(git worktree list*)"
  - "Bash(git log*)"
tags:
  - skill
  - factory
  - workflow
---

# delivery

## Request

$ARGUMENTS

```
delivery-1-search ─► stop 1 ─► delivery-2-plan ─► delivery-3-build ─► delivery-4-verify ─► stop 2
facts, contract      approval   test plan, design,  code ∥ tests        checks, reviews, PR    merge
                                tasks, sub-issues
```

A delivery takes one board issue (a feature, a task or a bug) to a merged pull request in four stages. Each stage is a skill of its own, run by the person in a session of its own; the only bridge between stages is the run folder `<repo>/.specs/<board_id>/` and git. What each stage reads and writes, the entry and exit checks, and the scorecard are fixed in `references/stages.md`.

This skill runs no stage. It reads the run folder and tells the person where the delivery stands and what to run next.

## Where a delivery stands

1. With no argument, ask for the issue's link or id. The board id is the issue's key as the board shows it: `ST-67` on Multica, `135` on GitHub.
2. When `.specs/<board_id>/` does not exist, the delivery has not started: say so, and tell the person to open a new session in the target repository, in auto mode (`claude --permission-mode auto`), and run `/tc96:delivery-1-search <board_id>`.
3. Otherwise read `scorecard.md`, and `run.md` for the session of each stage, and report one row per stage:

| Stage | Result | Round | Session | Off target |
| --- | --- | --- | --- | --- |
| Search | pass · fail · returned to … · not run | n | id | each indicator marked `off`, with its value and target |

4. Name the next step:
   - the first stage with no section, after one that passed: run that stage's skill in a new session;
   - a stage that `returned to <stage>`: run the named stage's skill again, with the reason the return gave;
   - a stage that failed: its reason, and that the same stage runs again in its own session;
   - Verify passed and the pull request is open: the merge waits on the person's request to `delivery-4-verify`.

Every fact in the report comes from the run folder or git, with the file it was read from. A section that is missing, or a scorecard line that does not follow `references/stages.md`, is reported as it is, never guessed.

## Reading the scorecard

- **A stage is judged by its own output.** Its exit check passed or it did not; its indicators are on or off target. A problem found late is charged to the stage that caused it: a contract row changed after stop 1 counts against Search, a return to Plan counts against Plan.
- **Returns are the cost of a weak stage.** Say how many rounds each stage took and what sent it back.
- **Targets are proposed defaults** until the repository has ten runs; the person changes them, and the change is written to `run.md` with their words.
