---
name: test-scope
description: Builds and refactors local test runs scoped to one source folder (declared map over bun test and Storybook plays), citing TEST-SCOPE-* IDs. Not for one test (bun-test-build), a story play (storybook-test) or CI.
tags:
  - skill
  - testing
  - storybook
  - bun
docs:
  - ../../docs/testing/test-scope.md
rules:
  - TEST-SCOPE
---

# test-scope

Set up, extend or refactor local test runs scoped to one source folder while code is being written: the declared-map approach (regression test selection with a static map) over `bun test` and Storybook plays in Vitest browser mode, with a discovery probe and an executable self-check. The skill says what to decide, in what order and what to run before delivering; the rule text is in the note. Check every Vitest and bun flag with `bunx vitest --help`, `bunx vitest list --help` and `bun test --help` in the target repository: versions change flags.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [Test Scope](../../docs/testing/test-scope.md) | § 6 the `TEST-SCOPE-01` to `TEST-SCOPE-15` rules and the measurements behind them; § 5.1 the choice of selection; § 3 the runner; § 5.2 and § 5.3 the diagnoses; § 7 the contract this skill implements | steps 1, 2 and the diagnose modes |
| [runner-blueprint.md](references/runner-blueprint.md) | the module layout of the runner | step 2 |
| [map-schema.md](references/map-schema.md) | the map and its test | steps 2 and 3 |
| [refactor-playbook.md](references/refactor-playbook.md) | baseline, change, same runs, compare | step 4 |
| [example-tc96-ui.md](references/example-tc96-ui.md) | the reference repository: the barrel measurement that ruled out `vitest --changed`, the trailing-slash bug, the inotify exhaustion and the indicator tables | before the first task |
| `scripts/discover.sh` | what a scoped runner has to work with | step 0 |
| `scripts/self-check.sh` | the mechanical checks | step 5 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| A question only ("why did the scope run 20 files?") | Answer from the rule by ID. For slow or broad runs read [Test Scope](../../docs/testing/test-scope.md) § 5.3. Write nothing. |
| Writing one `bun test` file | `bun-test-build`. |
| The `play` of a story | `storybook-test`. |
| A flaky or slow existing suite | `bun-test-review`; this skill does not judge individual tests. |
| CI configuration (sharding, matrices) | Outside this skill: the scope run is the commit stage, not the pipeline. |
| The repository forbids running tests locally | Deliver the runner and the map test, and say which steps were not run. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

Pick the mode, then run its steps.

| Task | Mode | Steps |
| --- | --- | --- |
| a repository has no scoped run yet | **build** | 0 → 1 → 2 → 3 → 5 → 6 |
| add a scope, a dependent or a watch file | **extend** | 0 → 3 → 5 → 6 |
| change the runner, the map or the Vitest config | **refactor** | 0 → 4 → 5 → 6 |
| watch mode does not rerun | **diagnose** | 0 → [Test Scope](../../docs/testing/test-scope.md) § 5.2 → 5 |
| a scope run is broader or slower than expected | **diagnose** | 0 → [Test Scope](../../docs/testing/test-scope.md) § 5.3 → 5 |

### 0. Discover the repository

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/discover.sh"          # from the repository root
```

It prints the Vitest config and its projects, the source and story roots, the barrels the stories import and how many files import each, an existing map and runner, and the inotify budget. Then read the repository's own rules: its `AGENTS.md` or `CLAUDE.md` (where tests live, which commands exist, the machine's resource limits, whether you may run tests at all). **The repository's rule wins over this skill's default**; say so when they differ.

### 1. Choose the selection (build mode)

Follow [Test Scope](../../docs/testing/test-scope.md) § 5.1 with the numbers from step 0. Any story-to-barrel count above a handful means a **declared map** (`TEST-SCOPE-05`). Do not adopt `vitest --changed` or `vitest related` without measuring the selection first, and never on a diff that holds `package.json` or a Vite/Vitest config (`TEST-SCOPE-06`).

### 2. Write the runner (build mode)

Follow [Test Scope](../../docs/testing/test-scope.md) § 3. Use runner-blueprint.md for the module layout and map-schema.md for the map. The decisions:

1. **Scope name = folder** under the source root; derive the `bun test`, story and lint paths (`TEST-SCOPE-01`).
2. Story filters end in `/` (`TEST-SCOPE-02`).
3. Skip a step with no tests or no stories, and say so; never pass an empty filter (`TEST-SCOPE-03`).
4. One theme project, `--maxWorkers=2` or the repository's lower limit (`TEST-SCOPE-04`).
5. Report every step with time, files, tests, passed, failed, skipped, reading Vitest counts from its JSON reporter (`TEST-SCOPE-10`).
6. Watch scenario only if wanted: fail fast on a dead watcher (`TEST-SCOPE-08`) and add the workspace sources to the watcher (`TEST-SCOPE-07`).
7. A `package.json` script (`test:scope`) and the agent-guide line (`TEST-SCOPE-12`).

Write the map test in the same change (`TEST-SCOPE-09`).

### 3. Add or change a scope (extend mode)

1. Try the derived scope first: `bun run test:scope <folder>`. Add a map entry **only** for dependents or watch files (`TEST-SCOPE-01`).
2. A dependent is a scope whose stories mount this one. Confirm it by reading the dependent's source for an import of this folder, not by guessing from names. An `import type` is not a dependent: `typecheck` covers it (`TEST-SCOPE-14`).
3. Declare only direct dependents; `--deps` follows the chain (`TEST-SCOPE-14`). Check the folder guides too: a hand-written "a change here also runs …" is a dependent waiting to be declared.
4. Count what `--deps` would run. Past the local budget, declare the dependents that fit and write in the folder guide which consumers stay with CI, counting the consumers of any shared folder that re-exports the scope (`TEST-SCOPE-15`).
5. Time the scope. Over about three minutes of plays, name a sub-scope for the edit loop (`TEST-SCOPE-13`), and put the watch files on the sub-scope, not on the folder.
6. Never copy a derivable path into the map. If a folder cannot be derived (its stories live elsewhere), fix the layout or extend the derivation; say which.
7. Update the map test if it lists expectations, and add the scope's commands to its folder guide (`TEST-SCOPE-12`).

### 4. Refactor without moving the numbers (refactor mode)

Follow refactor-playbook.md. In short:

1. On the current commit, run the affected scopes and keep the JSON (`TEST-SCOPE-10`).
2. Make the change.
3. Run the same scopes on the new commit. `files`, `tests` and `passed` must match per step; a difference is either a bug or an intended change you name in the PR.
4. Compare time only when `uptime` shows a similar load.

### 5. Self-check before delivering

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/self-check.sh"        # from the repository root
```

It checks the map for derivable paths and filters without `/`, the runner for skip guards and the JSON reporter, the map test, the Vitest watcher config, and the agent-guide line. Items it marks heuristic need reading to confirm.

Then actually run, in this order, one at a time:

```bash
bun test <map test>                          # TEST-SCOPE-09
bun run test:scope <one scope>               # the indicators table
bun run test:scope <one scope> --deps        # when the scope has dependents
```

"It should pass" is not verification. Report what did not run.

### 6. Report

1. The files changed, with the IDs each change satisfies.
2. The indicator table of every scope you ran, and the before/after rows for a refactor.
3. The selection decision and its measurement (build mode).
4. What was not run and why (no local tests allowed, watch budget, machine load).
5. For the pull request: which scopes ran with which counts, and that the full gate is CI's (`TEST-SCOPE-11`).

`bun-test-build` and `storybook-test` write the tests a scope runs; this skill decides which of them run together and how they are reported.
