---
title: Continuous Integration
kind: foundation
version: 1.0.0
description: "How a project's CI pipeline is shaped, for any provider: the four pillars Plan, Build, Test and Publish, the one required check, what each event runs, how a delivery split into many pull requests avoids paying for the same proof twice, pinned dependencies, least privilege, failures an agent can read, and what a local run of the pipeline proves. The CI-* rules, tool-agnostic. Read before writing or changing a CI workflow, its plan of jobs, a release job, or the branch rules that make CI the gate."
origin: tc96-claude
local-changes: []
defines: CI
rules: [TOOL, TEST]
aliases:
  - pipeline
  - continuous integration
  - merge gate
  - required check
---
# Continuous Integration

The checks themselves (lint, format, type check) are in
[tooling.md](tooling.md); which tests run where is in
[testing.md](testing.md). This foundation says how the pipeline that runs
them on every change is shaped. How one provider applies it is in `stack/`.

## Contents

1. The four pillars
2. Rules (`CI-*`)
3. What each event runs
4. A delivery in CI
5. Running the pipeline locally
6. Antipatterns
7. History

## 1. The four pillars

A pipeline is the set of jobs one change triggers. Its jobs fall into four
pillars, run in this order; each answers one question and hands its answer to
the next.

| Pillar | Question | Jobs | Hands to the next |
|---|---|---|---|
| **Plan** | What can this change break, and which jobs prove it? | one job, first and cheap | the job list, the test scope, the build and test matrices |
| **Build** | Does every deployable of the change build? | one job per deployable, in a matrix | one artifact per deployable and commit |
| **Test** | Is the change correct? | static checks (format, lint, type check), unit, examples, browser; then the gate check | the gate check's result |
| **Publish** | Is this commit, already proven, released as built? | tag, release, publish the artifacts | a version others can install or deploy |

Deploying a published version to an environment is outside this foundation.

The **gate check** is the last job of Test: it reads the result of every
other job and is the only check the branch rules require (`CI-01`).

## 2. Rules (`CI-*`)

- **`CI-01` One required check.** Every job of the pipeline feeds one gate
  check, which passes when each job succeeded or was skipped, and fails when
  one failed or was cancelled. The branch rules require that check and no
  other. A workflow is never skipped by a path filter: a required check whose
  workflow did not start stays pending, and the merge waits forever. Jobs are
  skipped by the plan instead.
- **`CI-02` The plan decides, once.** The first job reads the event, the
  changed files, the workspace graph and the labels, and returns the jobs to
  run, the test scope and the matrices. Every other job reads the plan's
  output; no job decides its own scope.
- **`CI-03` The scope follows the event.** A pull request runs what its
  change can break: the changed workspaces, their dependents and the
  workspaces that read the changed files. The merge queue, the default branch
  and a manual run run everything (`TEST-08`). A change to a file outside
  every workspace (the lockfile, a root config, the pipeline itself) widens to
  everything.
- **`CI-04` A draft or a documents-only change runs the static checks
  only.** Documents are the files only people read. A test input that lives
  among the docs (a feature file, a fixture) is not a document.
- **`CI-05` A tree is proven once.** When the same content (the commit's
  tree) already has a green gate check at full scope, the pipeline skips
  Build and Test and the gate check passes. The push to the default branch
  after the merge queue proved that content, a retarget that changes no file,
  and a rerun of a green tree cost one plan job.
- **`CI-06` Build once, reuse the artifact.** Each deployable is built once
  per commit, in the Build pillar. Every job that needs it (a bundle scan, the
  browser suite, Publish) uses that artifact, never a build of its own.
- **`CI-07` Publish only what was proven.** Publish runs after the gate
  check, in the same pipeline, on the default branch, and only when that
  commit's gate check succeeded. It ships the artifacts Build made for that
  commit and never builds or tests again. A version already tagged is not
  published twice.
- **`CI-08` Each job is a script a person can run.** A job calls one
  project script and carries no logic of its own (`TOOL-02`). One local
  command replays the plan of a change with the same scripts, so a red job is
  reproduced without reading the pipeline file.
- **`CI-09` Static checks and tests are separate jobs.** Format, lint, type
  check and each test level are their own jobs, so a failure names its kind
  and a fast check is not held by a slow one. A check job never writes
  (`TOOL-03`).
- **`CI-10` Everything the pipeline runs is pinned.** Each third-party step
  by its full commit, with the version beside it; the runtime by the project's
  version file (`TOOL-05`); the runner image by its name and version, never a
  moving `latest` label; a tool downloaded in CI by version and checksum. An
  update is a reviewed change, proposed by a bot or a person.
- **`CI-11` Least privilege.** The pipeline's token reads by default; a job
  asks for each write it needs. A checkout does not keep the token. Text from
  the event (a title, a branch name, a comment) reaches a command only through
  a variable, never pasted into it. No trigger that holds secrets runs code
  from a fork.
- **`CI-12` The pipeline is code.** A change to a pipeline file runs its
  linter and a security scanner in the pipeline itself, and the pre-commit
  hook runs the linter on the changed pipeline files (`TOOL-08`).
- **`CI-13` Every job is bounded.** Each job has a timeout. A new push to a
  pull request cancels its older run; a run on the default branch or in the
  merge queue is never cancelled by a newer one.
- **`CI-14` A failure is short.** Each job writes its first diagnostics as
  `file:line: message` and the command to rerun it locally to the run's
  summary, and marks the lines in the diff (`TOOL-10`). A person or an agent
  reads the summary first and the full log only when the summary is empty.
- **`CI-15` The default branch's health is tracked.** One issue stays open
  while the default branch's gate check is red, and closes when it is green
  again. Expensive suites that run on a schedule track their own.
- **`CI-16` Expensive suites run where they pay.** A suite that costs minutes
  per run (browser, load, a slow audit) runs on demand on a pull request, and
  on a schedule only when the default branch changed since its last green
  run. Load tests run only on a schedule (`TEST-09`).
- **`CI-17` A local run of the pipeline proves its wiring, never the
  change.** Running the pipeline file on a laptop shows that the plan's output
  reaches each job, the matrices expand and the gate check fails on a failing
  job. It does not prove permissions, timeouts or summaries, and it never
  replaces the pipeline as the gate (`TOOL-06`).
- **`CI-18` A delivery pushes when it is done.** The work of one delivery is
  pushed once, when its own checks passed locally, and its pull request is a
  draft until then. A push per commit starts a pipeline per commit.

## 3. What each event runs

| Event | Plan | Build | Test | Publish |
|---|---|---|---|---|
| pull request, draft or documents only | yes | no | static checks (`CI-04`) | no |
| pull request, ready | yes | the affected deployables | the affected scope (`CI-03`); expensive suites on demand (`CI-16`) | no |
| merge queue | yes | the affected deployables | everything | no |
| push to the default branch | yes; a tree already proven skips the rest (`CI-05`) | as needed | as needed | when the version changed (`CI-07`); health (`CI-15`) |
| schedule | only when the branch changed (`CI-16`) | as needed | the expensive suites | no |
| manual run | yes | everything | everything | no |

## 4. A delivery in CI

A delivery is one pull request: one spec, its plan, its build, one push
(`CI-18`). A feature is usually several deliveries, merged one after the
other through the merge queue. Most of a feature's CI cost is the same proof
paid for twice, so:

- The plan files and the run folder of a delivery are documents (`CI-04`);
  its feature files are test inputs and select their own examples.
- A pull request never carries an example that is red by design: the build
  ends before the pull request opens.
- The merge queue tests the content that will land; the push of that same
  content to the default branch is skipped (`CI-05`).
- The merge queue may test several pull requests in one group: one full run
  for the group, split and retried only when the group fails.
- A delivery stacked on another that changes base without changing a file is
  not tested again (`CI-05`).

## 5. Running the pipeline locally

Three local tools, each proving one thing:

| Tool | Proves |
|---|---|
| the local replay of the plan (`CI-08`) | the checks of this change, with the same scripts |
| a local runner of the pipeline file | the wiring of the pipeline (`CI-17`) |
| the pipeline linter and scanner (`CI-12`) | syntax, expressions, pinning, permissions, injection |

The local runner is for whoever changes the pipeline, its plan or a shared
action, before pushing. A delivery that does not touch them does not run it.
A job that writes to the provider (an issue, a tag, a release) never runs
locally.

## 6. Antipatterns

| Antipattern | Instead |
|---|---|
| Six required checks, one per job | one gate check (`CI-01`) |
| `paths:` on the workflow that holds a required check | the plan skips jobs (`CI-01`, `CI-02`) |
| Each job computes its own changed files | one plan job (`CI-02`) |
| The full suite on every push of every pull request | the affected scope on the pull request, everything in the queue (`CI-03`) |
| The default branch reruns what the merge queue just proved | skip a proven tree (`CI-05`) |
| The browser suite and the release each build the app | one build, one artifact (`CI-06`) |
| A release workflow that rebuilds and retests on a tag | publish the proven commit's artifact (`CI-07`) |
| A step pinned to `@v4` or `latest` | the full commit and the version beside it (`CI-10`) |
| `${{ github.event.pull_request.title }}` inside a shell command | the value through an environment variable (`CI-11`) |
| An agent reads a whole log to find one error | the run's summary (`CI-14`) |
| A push after each commit of a delivery | one push when the delivery is done (`CI-18`) |
| The pipeline run on a laptop counts as green | the provider's run is the gate (`CI-17`) |

## 7. History

### 1.0.0

First version: the four pillars, the gate check, the scope per event, a tree
proven once, build once and publish what was proven, pinning, least privilege,
short failures, and local runs.

#### What a project must change

1. Join every job in one gate check and require only it; remove path
   filters from the workflows that hold it.
2. Add a plan job and make each job read its output.
3. Pin every third-party step by commit and name the runner image.
4. Write each job's first diagnostics and rerun command to the run's summary.
