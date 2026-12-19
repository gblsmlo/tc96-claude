---
description: "Three worked requests: a happy-path audit and plan, a pipeline with paid steps on a shared machine, and an anti-pattern with its correction."
---

# Examples

## Happy path — audit and plan

Request: "our CI takes 20 minutes and runs everything on every push; plan it".

1. `discover.sh`: one workflow, one job, a Postgres service, `actions/checkout@v4` unpinned, the full suite on every
   pull request, last 20 main runs 17 green.
2. Audit: `CI-01` (3 red runs: a fixture with a fixed month and events "now"), `CI-03` (the full run stops at the
   first failing workspace), `CI-10`/`CI-11` (one job does everything), `CI-14` (every step pays for the database),
   `CI-20` (unpinned).
3. Plan: F0 fixes the fixture and makes the full run keep going; F1 adds `plan`, parallel jobs and `ci-ok`; F3 puts
   the database only in `db` and `integration`; F5 marks `ci-ok` as required (the person's decision).
4. Proof listed per phase; numbers from step 1 kept as "Today".

## Robust variant — a pipeline with paid steps and a shared machine

Request: "add agent reviews and stop paying for the security audit on every PR".

- Reviews: `review:<kind>` labels with a routing config and tests (`CI-30` … `CI-35`).
- The audit moves to its label only after the person confirms the budget decision (`CI-36`); its concurrency moves
  to the job (`CI-37`), and the generic review job excludes that label.
- `act` is run only after checking free disk and that the Docker engine starts a container; the leftover `act-*`
  containers are removed; the jobs it could not run are named in the PR body (`CI-39`, `CI-40`).

## Anti-pattern and correction

**Wrong:**

```yaml
on:
  pull_request:
    paths: ['apps/**']           # required check stays pending on a docs-only PR
concurrency:
  group: audit-${{ github.event.pull_request.number }}
  cancel-in-progress: true       # on a `labeled` workflow: any other label cancels the audit
jobs:
  test:
    steps:
      - uses: actions/checkout@v4                # unpinned, credentials persisted
      - run: echo "${{ github.event.pull_request.title }}"   # shell injection
      - run: bun run --sequential --filter '*' test          # stops at the first failing workspace
```

**Corrected:**

```yaml
on:
  pull_request:
    types: [opened, synchronize, reopened, ready_for_review]   # a plan job decides; ci-ok is required (CI-11, CI-17)
jobs:
  audit:
    concurrency:                                                # on the job (CI-37)
      group: audit-${{ github.event.pull_request.number }}
      cancel-in-progress: true
    steps:
      - uses: actions/checkout@<sha> # v7.0.1                  # CI-20
        with: { persist-credentials: false }                   # CI-22
      - env: { TITLE: "${{ github.event.pull_request.title }}" }
        run: echo "$TITLE"                                     # CI-23
      - run: bun run --sequential --no-exit-on-error --filter '*' test   # CI-03
```
