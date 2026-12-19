---
description: "The CI-* rules in audit order: trust, cost, safety, agents, local proof; each with what to check, why and how to see it."
defines: CI
---

# CI rules (`CI-*`)

Each rule says what to check, why, and how to see it. Audit them in this order: a cheap pipeline on a suite that lies
is still useless.

## Trust: main is green and the suite tells the truth

- **CI-01 — Green main before anything else.** No pipeline change is "done" while the default branch fails or flakes:
  every later measurement would be noise. See: `gh run list --branch main --limit 20 --json conclusion,headSha`.
- **CI-02 — Failures are reproduced, not retried.** A job that passes on re-run is a flaky test with a cause
  (`flaky-causes.md`), never a reason to add `retry`. See: `gh run view <id> --log-failed`.
- **CI-03 — Every failure is visible in one run.** A monorepo runner that stops at the first failing workspace hides
  the rest (for example `bun run --sequential --filter '*' test` without `--no-exit-on-error`). The CI's full run keeps
  going and reports the first non-zero exit at the end.
- **CI-04 — Tests do not read a developer's environment.** A test or build that passes only with a local `.env` fails
  on the runner. Fixed values live in a committed `.env.test` (or are passed explicitly to the spawned process).
- **CI-05 — Fix the test or the setup, never the assertion.** A correct test that fails means the code is wrong;
  report it as a product bug.
- **CI-06 — No clock in fixtures.** A fixture that fixes a period but creates events "now" breaks the next month. Pin
  every date the assertion depends on.
- **CI-07 — Heavy setup outside timed hooks.** A shared fixture built in the first `beforeAll`/`beforeEach` (a
  migrated in-memory database, a compiled bundle) can exceed the runner's default hook timeout (5 s in `bun test`) on
  a 2-vCPU runner while passing on a laptop. Build it at module load (no time limit) or once per process, then clone
  it per test.
- **CI-08 — Parallel requests in UI tests are awaited by outcome, not by order.** Two requests that load in parallel
  can resolve in either order; wait for every observable result (`until(a && b)`) or hold one with a deferred promise
  until the earlier state was asserted.

## Cost: run only what the change needs

- **CI-10 — Core jobs.** Every non-document change runs `static` (format and lint), `typecheck` and `unit`, as separate
  parallel jobs, each with its own timeout.
- **CI-11 — A plan job picks the jobs.** One `plan` job reads the change (`git diff base...HEAD`) and a rules file
  (`.github/ci/plan.json`: job → globs) and outputs the job list and the unit scope (`all`, `affected`, `none`):
  - draft pull request → `static` only;
  - documents only → `static` only;
  - a file outside every workspace (lockfile, root config, `.github/`) → everything;
  - otherwise core jobs with affected tests, plus each repository job whose globs match;
  - push to the default branch, `workflow_dispatch`, `schedule` → everything, every test.
- **CI-12 — One script per job, the same everywhere.** Each job runs `bun run ci:<job>` (or the package manager's
  equivalent); `ci:local` runs the planned jobs in order on a laptop. The YAML holds no logic a laptop cannot run,
  except steps that need a service container.
- **CI-13 — Run each job script once before writing its YAML.** Generated files a linter or type checker needs (a
  framework's `sync`, codegen) show up as local failures here instead of red CI.
- **CI-14 — Services only where needed.** Only the jobs that talk to a database or a queue declare the service
  container; jobs that use an in-memory database start nothing.
- **CI-15 — Affected tests never use the test runner's own `--changed`.** Its import graph may not follow an import of
  another workspace by package name, so a dependent's failure passes. Select workspaces by the manifest graph (the
  touched workspace and its dependents, `...<name>` filters) plus workspaces whose tests read other folders.
- **CI-16 — `cancel-in-progress` only on pull requests.** `cancel-in-progress: ${{ github.event_name ==
  'pull_request' }}`: every commit on the default branch keeps its own result.
- **CI-17 — One aggregator is the required check.** `ci-ok` needs every job, runs `if: always()`, and passes when each
  result is `success` or `skipped` (`jq -e 'all(.[]; .result == "success" or .result == "skipped")'` over
  `toJSON(needs)`). A job skipped by `if:` counts as passing; a workflow skipped by `paths:` leaves a required check
  pending forever, so never gate a required workflow with `paths:`.
- **CI-18 — Renaming a required job breaks merges.** Check the required checks (branch protection or rulesets) before
  renaming or removing a job. A private repository on a free plan answers 403 to that API: no protection exists, say
  so.
- **CI-19 — Cache the package manager download cache, keyed on the lockfile**, in one composite setup action
  (`.github/actions/setup`) that every job uses.

## Safety: the workflow cannot be turned against the repository

- **CI-20 — Every `uses:` pinned by full SHA**, the tag in a comment (`@<sha> # v7.0.1`). Get the SHA with
  `gh api repos/<owner>/<action>/git/ref/tags/<tag> --jq .object.sha` (dereference annotated tags).
- **CI-21 — `permissions: contents: read` at the top**; a job that writes (comments, labels) raises only what it needs.
- **CI-22 — `persist-credentials: false` on every checkout.**
- **CI-23 — Event values reach `run:` through `env:`**, never interpolated (`${{ github.event.* }}` inside `run:` is a
  shell injection).
- **CI-24 — `zizmor --min-severity medium .github` and `actionlint` are clean.** A finding kept on purpose is ignored
  inline on the exact line zizmor reports (`# zizmor: ignore[<audit>]`), with the reason in a comment above.
  Recurrent ones: `unpinned-uses`, `artipacked` (credentials persisted), `dangerous-triggers` (`issue_comment`,
  `pull_request_target`), `cache-poisoning` (a release or tag workflow restoring a cache: disable the cache there).
- **CI-25 — Fork pull requests get no secrets and run no agent.** Guard paid or writing jobs with
  `github.event.pull_request.head.repo.full_name == github.repository`.
- **CI-26 — Step outputs hold no line break**; refuse to write one rather than corrupt `GITHUB_OUTPUT`.

## Agents: paid reviews on demand

- **CI-30 — One label starts one paid run.** `pull_request: types: [labeled]`, job `if:` on the label name; the label
  is removed at the end (`if: always()`), so putting it back runs again. Nothing paid runs on push.
- **CI-31 — Routing lives in a config, not in YAML.** `.github/agent-review/reviews.json`: label → prompt file, model,
  max turns, optional paths. A script decides `run`/`reason` and writes step outputs; unit tests cover it.
- **CI-32 — A review with paths runs only when a changed file matches**; otherwise the workflow comments the reason on
  the pull request.
- **CI-33 — Prompts judge by the repository's rules**, not the reviewer's machine: a `common.md` (scope = the diff,
  where the rules live — agent guide, nested guides, ADRs — finding format, severity, one summary comment with a hidden
  marker) and one focus file per kind. CI sees no local agent or skill.
- **CI-34 — The token is checked before the paid step** and fails with the exact secret to add; the action gets a
  minimal `--allowedTools` and `--max-turns`.
- **CI-35 — `ACT=true` skips the paid and the GitHub-writing steps**, so `act` proves the routing for free.
- **CI-36 — Moving a paid audit from "every pull request" to "on demand" is the person's decision** (budget). Propose
  it; never weaken a security control on your own initiative. When one label must start a different workflow (a
  managed security audit), exclude it from the generic agent-review job so one label never pays twice.
- **CI-37 — Concurrency of a `labeled` workflow lives on the job.** Every label on the pull request triggers the
  workflow; a workflow-level `concurrency` with `cancel-in-progress` would let an unrelated label cancel a running
  audit. Put the group on the job (skipped jobs take no group) or include the label name in it.

## Local proof

- **CI-38 — Prove before pushing**, in order: runner unit tests → each `ci:<job>` → `actionlint` → `zizmor` → `act`
  with fake events (`.github/ci/events/*.json`: draft, ready, labeled per review kind).
- **CI-39 — `act` runs in a plain clone with enough disk.** It cannot read a git worktree that uses
  `extensions.worktreeConfig`; `-n` (dry run) does not evaluate `if:` that read another job's outputs; it needs free
  disk on the host and in the Docker VM (a full host disk can leave the VM read-only until it restarts). Remove the
  containers it leaves (`docker ps -a --filter name=act-`).
- **CI-40 — Unproven is written down.** A job `act` could not run is named in the PR body; the pull request's CI is
  its first run, and the full gate is always CI's.
