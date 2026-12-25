---
title: Testing
kind: foundation
version: 1.2.0
description: "What each test level proves, how to pick the lowest level that proves a rule, doubles, flaky tests, scoped local runs, recorded results that are reused and the full suite in CI: the TEST-* rules, tool-agnostic."
origin: tc96-claude
local-changes: []
defines: TEST
rules: [CI, TOOL]
---
# Testing

Where each level lives in a project, its commands and its registries:
`TESTING.md`. How a tool writes and runs them:
`stack/`.

## Contents

1. Levels
2. Rules (`TEST-*`)
3. Choosing a level
4. Antipatterns
5. History

## 1. Levels

| Level | Proves | Runs against | Typical cost |
|---|---|---|---|
| Static | types, imports and boundaries hold; nothing runs | the source | seconds |
| Unit | one rule of one unit, in isolation | the unit's code, no I/O | milliseconds per test |
| Integration | a unit with what it really talks to: the store with a database, the route with its use-case | a real dependency, local | seconds |
| Contract | both sides of an API agree on the contract | the contract and each side | seconds ([schema-first.md § 10](schema-first.md#10-proofs)) |
| Component | a component renders each state and answers each interaction | the component, mounted | seconds |
| End-to-end | a journey across the whole system works for a person | the running system, through the UI | minutes |
| Accessibility | a page or component meets the target of [accessibility.md](accessibility.md) | automated rules plus a manual pass | seconds to hours |
| Load | the system meets the targets of [performance.md](performance.md) under traffic | a production-like environment | minutes to hours |

## 2. Rules (`TEST-*`)

- **`TEST-01` The lowest level that can prove a rule proves it.** A rule of
  the domain is a unit test, a query is an integration test, a journey is an
  end-to-end test only when no lower level proves it. Each end-to-end test
  names what no lower level proves.
- **`TEST-02` Every acceptance criterion has a proof.** A spec's criterion
  names its level and test file; a criterion with no test is not done.
- **`TEST-03` A test can fail.** It asserts an outcome a person would notice;
  a test that passes with the code deleted is removed.
- **`TEST-04` Refusals are tested like values.** Each refusal a contract
  declares has a test that produces it.
- **`TEST-05` Doubles replace only what is slow, paid or outside the system.**
  Each double has a test, or a contract test, that keeps it honest. The
  domain is never mocked in its own tests.
- **`TEST-06` A flaky test is quarantined, owned and dated**, never retried
  until green. Quarantine is a registry row with a deadline to fix or delete.
- **`TEST-07` Tests are independent.** No order, no shared state, no
  dependence on the clock or the network unless the test controls them.
- **`TEST-08` Locally, run the scope that changed; CI runs the rest.** The
  local scope is the changed workspaces and the workspaces that declare one of
  them directly; in a project of one package, the folders edited. Indirect
  dependents are CI's (`CI-03`). A change outside every workspace (the
  lockfile, a root config) never widens the local scope: the run names those
  files as left to CI. The full suite is not a step before the pull request;
  a person may ask for it. While editing, a smaller run (the folder edited)
  is enough.
- **`TEST-09` Every level runs in the CI gate** and blocks a merge on failure,
  except load, which runs on a schedule.
- **`TEST-10` One command holds the local scope.** `test:changed`, a script of
  the root `package.json`, runs the type check and the tests of the scope of
  `TEST-08`; when a project declares it, every local step (a git hook, an
  agent's stop hook, the check before a pull request) calls it and computes no
  scope of its own (`TOOL-02`). The script:
  - compares with the merge base with the default branch, uncommitted and
    untracked files included, and fails when it finds no merge base: an
    unknown scope is not a pass;
  - names in one line the files it left to CI;
  - exits 0 when nothing in a workspace changed, and non-zero when a check
    fails.
- **`TEST-11` A check that passed is not run again on the same code.** A
  local step of an agent (a task, the end of a build, a judge, the stop hook,
  the check before a pull request) runs its command through a recorder, a
  script that runs the command and writes a record: the command, the folder it
  ran in, the state of the code, the exit code, the time, the counts and the
  path of the output. The state of the code is every tracked and untracked
  file that is not ignored, uncommitted ones included, the run log of a
  delivery aside. A record is reused only when it is a pass, the state of the
  code is the same and it holds the same command in the same folder: a
  narrower command never stands for a wider one, and a failed run is never
  reused. Anything else runs again. A record is written only by the recorder,
  never by hand, so whoever reads it reads what a command produced. In the
  tc96 plugin the recorder is `hooks/check-record.py`.
- **`TEST-12` Without the CI gate, the full suite runs once locally before
  the merge.** The local scope of `TEST-08` and the reuse of `TEST-11` rest on
  `TEST-09`. When CI does not run for a project or for a pull request (no
  workflow, checks that never start), the full suite runs once on the final
  code before the merge, and the pull request says that it replaced CI.

## 3. Choosing a level

```
Does the rule live in one unit with no I/O?            → unit
Does it need a real database, queue or file system?   → integration
Is it about what crosses an API?                      → contract
Is it about how a component looks or reacts?          → component
Does it need the whole system, through the UI?        → end-to-end
```

## 4. Antipatterns

| Antipattern | Instead |
|---|---|
| An end-to-end test per acceptance criterion | the lowest level per criterion; end-to-end for the journey |
| Mocking the module under test | test the real module; double only its outside edge |
| Snapshot of a whole page as the only assertion | assert the outcome a person sees |
| Retrying a failing test in CI until it passes | quarantine it (`TEST-06`) |
| Running the full suite on every local edit, or before a pull request | the scope that changed (`TEST-08`) |
| Each local step with its own idea of what changed | one command (`TEST-10`) |
| Each stage of a delivery running the same suite on the same code | one recorded run, reused (`TEST-11`) |
| A result copied into a log by hand | the record the recorder wrote (`TEST-11`) |

## 5. History

### 1.2.0

`TEST-11`: a check that passed is recorded by a script and reused while the
code and the command are the same. `TEST-12`: when CI does not run, the full
suite runs once locally before the merge.

#### What a project must change

1. Nothing in code. An agent of the tc96 plugin runs its checks through the
   recorder by itself.
2. A project whose CI is off: expect one full local run before each merge.

### 1.1.0

`TEST-08`: the local scope stops at the direct dependents, and a change
outside every workspace no longer widens it; CI runs both. `TEST-10`: one
command, `test:changed`, holds that scope for every local step.

#### What a project must change

1. Declare `test:changed` in the root `package.json` as `TEST-10` says, and
   call it from the pre-push hook. A project without it keeps its scoped
   commands.
2. Check that CI runs the indirect dependents, and everything on a change of
   the lockfile or a root config (`CI-03`): no local step does any more.
3. Remove the full suite from the steps before a pull request.

### 1.0.0

First version.
