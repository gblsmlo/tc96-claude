---
description: How to refactor the scoped runner without moving the numbers.
---

# Refactor playbook

For a change to the runner, the map, the Vitest config or the folder layout the scopes derive from (`TEST-SCOPE-10`).

## 1. Baseline on the current commit

```bash
uptime                                             # note the load
TC96_TEST_SCOPE_DIR=$TMPDIR/scope-before bun run test:scope <scope>
TC96_TEST_SCOPE_DIR=$TMPDIR/scope-before bun run test:scope <scope> --deps   # when it has dependents
```

Pick the scopes the change touches. A change to derivation or to the Vitest config touches every scope: run the one with dependents and one derived scope with no bun tests (it exercises the skip).

## 2. Make the change

Keep it to one concern per commit: a runner change, a map change and a config change are three commits, so a moved indicator points at one of them.

## 3. Same runs on the new commit

```bash
TC96_TEST_SCOPE_DIR=$TMPDIR/scope-after bun run test:scope <scope>
```

## 4. Compare

| Indicator | Must | When it differs |
| --- | --- | --- |
| files per step | equal | a filter changed (trailing slash, derivation, dependents) |
| tests, passed | equal | files changed, or a test broke |
| failed | equal (usually 0) | a new failure is a regression; an old one is reported, not fixed here |
| skipped steps | equal | a skip guard changed |
| time | within noise at similar load | compare only when `uptime` matches; otherwise rerun later |

A difference that is intended (the trailing-slash fix dropped 10 unrelated files) goes into the PR with both rows.

## 5. Checks a refactor commonly forgets

- The map test still passes (`TEST-SCOPE-09`).
- The agent guide and the scope guides still name the right command and flags (`TEST-SCOPE-12`).
- A flag removed from the runner is removed from its usage line and its docs.
- The Vitest config change did not alter `vitest run`: rerun one scope's plays and compare counts.
