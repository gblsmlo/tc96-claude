---
title: Plan — a delivery checks only what it changed
kind: review
description: "Plan that stops a delivery from running the whole test suite locally: one project command, test:changed, run by the stop hook, pre-push, git-ship and fullstack-solo; the changed workspaces and their direct dependents locally, everything else in CI. Holds the decisions, the moon traps measured in tc96-mono, the edits per repository and the acceptance criteria. Read before changing bun-verify.sh, TEST-08, TOOL-12, the moon guide or the checks a stage of a delivery runs."
status: accepted
rules: [KNOW, WRITE, TEST, TOOL, CI, MOON]
---

# Plan: a delivery checks only what it changed

## Contents

1. Goal
2. Decisions
3. Facts measured
4. The contract: `test:changed`
5. Edits in tc96-claude
6. Edits in tc96-mono, the use case
7. Acceptance criteria

## 1. Goal

`TEST-08` already says "locally, the scope that changed". The stop hook, the
moon setup and the pre-pull-request step still reach the whole suite. This
plan gives every local step one command with one scope.

## 2. Decisions

Accepted by the owner on 2026-12-24.

| # | Decision |
|---|---|
| D-1 | The local scope is the changed workspaces and the workspaces that declare one of them **directly**. Indirect dependents are CI's. |
| D-2 | A change outside every workspace (the lockfile, a root config) never widens the local scope. The run names those files as left to CI. |
| D-3 | One command, `test:changed`, holds the scope. Every local step calls it. |
| D-4 | CI keeps its scope: `moon ci` with `--affected-depth deep` on a pull request, everything on the default branch. |
| D-5 | The full suite is not a step before the pull request. A person may still ask for it. |

## 3. Facts measured

In tc96-mono at `33c549e`, moon 3.0.0-alpha.2, on 2026-12-24:

- `--affected-depth` counts hops between **tasks**. The `sources` task of the
  moon guide sits between two tests, so `direct` selects no dependent and `2`
  selects the direct ones. A change in `packages/core/tasks` selected 5 tests
  with `direct`, 9 with `2` and 12 with `deep`.
- `moon run --affected --stdin` reads `{"files": [...]}`. With one path per
  line it ran all 30 `test` tasks, with no warning.
- A change in `bun.lock` selects every `test`, through `implicitInputs: '/*'`.
- An unaffected run exits 0.
- `apps/api:test` takes 16 s and runs for a change in any workspace, because
  one of its tests scans the repository and its inputs are `/apps/**/*` and
  `/packages/**/*`. The three other repository readers take under 1 s each.

## 4. The contract: `test:changed`

A script of the root `package.json`. Any project may declare it.

- Runs the type check and the tests of the scope of D-1, against the merge
  base with the default branch, uncommitted and untracked files included.
- Names the files it left to CI (D-2), in one line.
- Exits 0 when nothing in a workspace changed, non-zero when a check fails.
- Fails when the merge base cannot be found: an unknown scope is not a pass.

## 5. Edits in tc96-claude

1. `hooks/bun-verify.sh`: when the root `package.json` has `test:changed`,
   run it once from the root in place of the per-package loop. Block with its
   output and `bun run test:changed` as the command to rerun. The edit mark,
   the "unchanged since last pass" skip and the limit of 3 blocks stay.
   Without the script: direct dependents only (D-1), no widening (D-2), and the
   block message and the log name the files left to CI.
2. `tests/hooks.sh`: cases for the delegation (runs once, passes silent, fails
   with the command), a transitive dependent left out, a root config change
   that does not widen. The case that asserts the widening is replaced.
3. `hooks/README.md` and the description of `hooks.json`.
4. Foundations: `TEST-08` (D-1, D-2), `TOOL-12` and `tooling.md` §§ 4 to 6
   (pre-push runs the scope; the project layer is CI's), with their History.
5. Guides: `moon.md` (the runner, the two traps of § 3 as `MOON-*` rules, the
   repository readers), `lefthook.md` (pre-push calls `test:changed`),
   `bun.md` where it states the former scope.
6. `skills/git-ship`: the check is `bun run test:changed` when the project has
   it. `bun run check` stays for a project without it. A check that passed on
   the same commit with a clean tree is reported, not run again.
7. `skills/build-judge` step 7: `test:changed` when the project has it.
8. `agents/fullstack-solo.md` stage 4: `test:changed`, the examples of the
   specs, then only the ripple suites `test:changed` did not run.
9. `templates/monorepo/AGENTS.md` and `templates/single/AGENTS.md`: the scoped
   command first; the full suite named as CI's.
10. `tests/consumers/` through its `--update`; plugin version and `CHANGELOG.md`.

## 6. Edits in tc96-mono, the use case

1. `packages/tooling/hooks`: `src/test-changed.ts` and its test. It lists the
   changed files, keeps those inside a workspace, and hands them to
   `moon run :test :typecheck --affected --stdin --affected-depth 2`.
2. Root `package.json`: `test:changed`; `ci:affected`, the name the pre-push
   hook of `tc96-ci-kit` calls, runs it.
3. `no-verified-bypass.test.ts` moves from `apps/api` to
   `packages/tooling/package-checks`, already a repository reader, and
   `apps/api:test` goes back to its own inputs. Every reference follows it.
4. Docs: `AGENTS.md`, `README.md`, `docs/guidelines/ci.md` and `testing.md`,
   `docs/architecture/overview.md`, `docs/process/waves.md` where they ask for
   `bun run check` before a pull request; decision record `0021`.
5. `docs/foundations/` and `docs/stack/`: projected again from § 5, once done.

## 7. Acceptance criteria

| ID | Criterion | How checked |
|---|---|---|
| AC-1 | A change in one workspace runs its tests and type check and those of its direct dependents, no indirect one | `test:changed` on an edit of `packages/core/tasks` |
| AC-2 | A change in `bun.lock` alone runs no test and is named as left to CI | `test:changed` on that edit |
| AC-3 | A failing test in scope makes `test:changed` exit non-zero | a broken test |
| AC-4 | The stop hook of the plugin runs `test:changed` in tc96-mono, and blocks when it fails | the hook run on the worktree |
| AC-5 | A change in `packages/infra/helpers` does not run `apps/api:test` | the task list of the run |
| AC-6 | CI selects what it selected before, minus `apps/api:test` for unrelated changes | `ci.yml` unchanged; `moon query` with `deep` |
| AC-7 | `bin/validate.sh` passes in tc96-claude | its output |
