---
name: ci
description: 'Audits, plans and rebuilds GitHub Actions CI against CI-* rules with a phased plan (F0 green main to F5), proven locally. Not for one test (bun-test-build, bun-test-review), scoped runs (test-scope), PR mechanics (git-ship).'
tags:
  - skill
  - ci
  - github-actions
---

# ci

Audit a repository's CI, write the plan that fixes it, and prove every step locally before it is pushed. A read-only
discovery script runs first; the rules are `CI-01` … `CI-40` in [rules.md](references/rules.md).

**The repository's own rules win** (its `AGENTS.md`, `CLAUDE.md`, contributing guide): who runs git, which commands
exist, how many workers the machine allows, which files must never be edited. Say so when they differ from a `CI-*`
default.

## References

| File | Holds | Read at |
| --- | --- | --- |
| `scripts/discover.sh` | read-only discovery of workflows, scripts, tools and recent runs | step 0 |
| [rules.md](references/rules.md) | the `CI-*` rules, in audit order | step 1, and every step that cites an ID |
| [plan-template.md](references/plan-template.md) | the plan document | step 2 |
| [flaky-causes.md](references/flaky-causes.md) | why a test fails on CI and passes locally | step 3 |
| [pipeline-blueprint.md](references/pipeline-blueprint.md) | plan job, rules file, `ci.yml` and `agent-review.yml` skeletons, a paid audit moved to on demand | step 4 |
| [local-proof.md](references/local-proof.md) | runner tests, actionlint, zizmor, act, clean-up | step 5 |
| [examples.md](references/examples.md) | a happy path, a robust variant, an anti-pattern | before the first delivery |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("is `ci-ok` a good required check?") | Answer from the rule's ID; change nothing. |
| One test is wrong and CI is not the question | `bun-test-review`, `bun-test-build`. |
| Scoped local test runs while coding | `test-scope`. |
| Open, retarget or check a PR from the terminal | `git-ship`. |
| Deploy, hosting, secrets rotation | Not covered here; say so. |
| Required checks, rulesets, branch protection | The person manages them; state the decision for them. |
| `.github/workflows` does not exist | Skip step 1; start at the plan (step 2). |

## Steps

| Request | Mode | Run steps |
| --- | --- | --- |
| "is our CI healthy", "why is it slow or red" | audit | 0, 1, 6 |
| "plan the CI", a new repository, a migration | plan | 0, 1, 2, 6 |
| main is red or flaky | green (F0) | 0, 3, 6 |
| build the planned pipeline | build | 0, 4, 5, 6 |
| bring a pipeline proven in one repo to another | port | 0, 1, 4, 5, 6 |

### 0. Discover

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/discover.sh"     # from the repository root; read-only
```

It prints every workflow with its triggers, `concurrency`, `permissions`, service containers and secrets; each
`uses:` not pinned by SHA; the root scripts for test, lint, typecheck and check, and whether they stop at the first
failing workspace; the tools available (`actionlint`, `zizmor`, `act`, `gh`); free disk; and the last CI runs of the
default branch. Then read the repository's agent guide. Record the numbers: they are the "before" of the plan.

Before starting any heavy run (full suite, `act`, a build), check what else runs on the machine (processes, ports,
other worktrees). One heavy run at a time.

### 1. Audit

Walk [rules.md](references/rules.md) in its order: **trust first** (is main green, and does the suite say the truth), then
**cost** (what runs per change), then **safety** (pins, permissions, triggers), then **agents**, then **local proof**.
For each finding: the rule ID, `file:line`, the evidence (a command and its output, verbatim), the smallest fix, and
which phase fixes it. A rule the repository does not need (no database, no client bundle) is "not applicable", not a
pass.

Measure, do not guess: the suite's wall time and test count, the slowest job, how many runs failed on main in the last
week and why (`gh run list`, `gh run view --log-failed`). A claim about slowness without a number is labeled
"inference".

### 2. Write the plan

Use [plan-template.md](references/plan-template.md). The phases are fixed in order, because each one depends on the one before:

- **F0 — Green main.** Nothing else is trustworthy while the default branch fails or flakes (`CI-01`).
- **F1 — Plan and parallel jobs.** A `plan` job picks jobs per change; jobs run in parallel; `ci-ok` aggregates.
- **F2 — Agent review by label.** Paid reviews start from a label, never on every push.
- **F3 — Port / repository jobs.** Database, integration, bundle checks, each gated by paths.
- **F4 — Cost and speed.** Caches, sharding, runner sizes, measured against F0's numbers.
- **F5 — Governance.** Required check = `ci-ok`, budgets for paid steps, the agent guide updated.

Each phase states: goal, use cases (who triggers what, what runs, what it costs), files touched, how it is proven
locally, how it is proven on GitHub, and the decision the person must take (if any). Publish the plan as a document the
person can share when the environment allows it.

### 3. Make main green (F0)

1. Run the **whole** suite once with every failure visible (`--no-exit-on-error` or the runner's equivalent), with a
   timeout, and save the log. A run that stops at the first failing workspace hides the rest (`CI-03`).
2. Classify each failure with [flaky-causes.md](references/flaky-causes.md): clock-dependent fixture, a developer's env file, a race
   between parallel requests, heavy setup inside a timed hook, order dependence, a real network call.
3. Fix the test or the setup, never the assertion (`CI-05`). A correct test that fails means the code is wrong: report
   it as a product bug instead.
4. Re-run each fixed package three times in a row; then the affected packages once. Report time, files, tests,
   passed, failed, skipped.

### 4. Build the pipeline

Follow [pipeline-blueprint.md](references/pipeline-blueprint.md): the plan job, the rules file, the `ci:<job>` scripts, the composite setup
action, the jobs, `ci-ok`, and — for F2 — the label-routed agent review. Decisions to take in order:

1. Which jobs are **core** (every non-document change): static, typecheck, unit (`CI-10`).
2. Which jobs are **repository jobs**, and the globs that select each one (`CI-11`). A job that needs a service
   container (Postgres) gets it alone; the other jobs start nothing (`CI-14`).
3. What each job runs is a root script `ci:<job>`, the same on a laptop and on the runner (`CI-12`). Run each script
   once locally before writing the YAML: generated types a linter needs show up here, not in CI (`CI-13`).
4. Every action pinned by SHA with the tag in a comment, `persist-credentials: false`, `permissions: contents: read`
   at the top, event values passed through `env:` (`CI-20` … `CI-24`).
5. Agent review: one label = one paid run, the label removed after it; a review that names paths runs only when a
   changed file matches; forks excluded; the token checked before the paid step; concurrency on the job, not the
   workflow (`CI-30` … `CI-35`, `CI-37`).
6. A paid audit or review that ran on every pull request moves to a label **only** when the person decides it
   (budget). Never weaken a security control on your own initiative; propose it as a decision (`CI-36`).

### 5. Prove it locally

Follow [local-proof.md](references/local-proof.md). In order: the runner's unit tests → each `ci:<job>` script → `actionlint` →
`zizmor --min-severity medium .github` → `act` with the fake events of `.github/ci/events/`. Check free disk before
`act` (a full disk can leave the Docker VM read-only), run it in a plain clone outside any worktree, and remove the
containers it leaves. When `act` cannot run, say which jobs went unproven and let the pull request's CI be their first
run — written in the PR body.

### 6. Deliver

Return, in the person's language:

```
Summary: <one paragraph — what the CI does now, what changed>
Findings / Changes: <rule ID · file:line · evidence · fix · phase>
Proof: <each command, time, counts, exit code; what was NOT run and why>
Decisions for the person: <one line each, e.g. required check, budget, token>
Left running / cleanup: <every process, container, worktree, temp folder — and that each is down>
```

Facts point to a file, a command's output or a test; inferences are labeled ("Inference: X, because Y").

## Self-check

- [ ] Discovery ran and its numbers are in the plan as the "before".
- [ ] Every finding cites a `CI-*` ID and evidence; nothing asserted without it.
- [ ] Main was green (or its failures named) before any pipeline change was proposed as done.
- [ ] Only `ci-ok` is proposed as required; no job renamed while it is a required check.
- [ ] No `uses:` without a SHA; `zizmor` and `actionlint` clean, or each remaining finding justified inline.
- [ ] Every paid step: label- or dispatch-triggered, removed label, skipped under `ACT`, fork-safe.
- [ ] Each `ci:<job>` was run locally once, or its absence explained.
- [ ] Unproven jobs are named in the PR body.
- [ ] Every container, server, temp clone and worktree started is stopped or removed.
