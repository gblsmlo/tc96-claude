---
name: bun-test
description: 'Writes, fixes or reviews tests run by bun test (bun:test), their preload, bunfig.toml [test] and their CI step, against the BUN-TEST-* rules it holds and the TEST-* rules. Use whenever a change, bug or review is about a Bun test, even if Bun is not named: a test that passes alone and fails in the suite, a spy or module mock leaking into other tests, a flaky wait in a component test, a frozen date that is not frozen, a coverage gate that passes below its threshold, snapshots updated in CI, a test file that never runs, or "review these tests". Not for which level proves a rule (TEST-*), Playwright end-to-end tests, or suites run by Vitest or Jest.'
version: 3.1.0
defines: [BUN-TEST]
rules:
  - TEST@^1
---

# bun-test

Get tests run by `bun test` right, in one of two modes. The rules are below,
the code that applies them is in [examples](references/examples.md); the API
comes from [bun.com/docs/test](https://bun.com/docs/test); the setup
is in [Bun](../../docs/stack/typescript/bun.md) § 4.

| Asked to | Mode | Changes files |
| --- | --- | --- |
| write, fix, set up a test, its preload or its CI step | write | yes |
| review, audit, check | review | no |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| The suite runs under Vitest or Jest (`vitest`/`jest` in `scripts.test`) | Out of scope; say so and stop. |
| Which level should prove a rule, or what to double | `TEST-01`, `TEST-05` ([Testing](../../docs/foundations/testing.md)); this skill writes the test once the level is chosen. |
| A browser end-to-end test | Out of scope: Playwright. |
| A test fails because the code under test is wrong | write: report it with the failing assertion; never weaken the test to pass. |
| A dependency to install (happy-dom, Testing Library) | Ask before installing. |

## Steps

1. **Setup.** Read the Bun version (`bun --version`, `.bun-version`), `bunfig.toml [test]` and its preload files. A project file with `defines:` for `BUN-TEST` (`grep -rlE "^defines:.*BUN-TEST" docs`) wins over this skill; say so under `Open`.
2. **Scope.** write: the test file, the code it covers and the preload it needs. review: the files named, else the diff (`git diff --name-only <base>...HEAD`), else the package; keep test files, preloads, `bunfig.toml` and the CI test step. review keeps `git status --short` for step 5.
3. **Apply the rules below.** write: open the section of [examples](references/examples.md) for the case (file and run, `bunfig.toml`, preload, isolation, time, async, snapshots, component, CI) and follow its shape; a departure the rules or the project require goes under `Open`. review compares against the same section, and also scans for candidates; a hit is confirmed only by its rule line and reason:
   `grep -nE "spyOn|mock\.module|test\.(only|skip|concurrent)|done\)|setTimeout|Bun\.sleep|useFakeTimers|expectTypeOf|toMatchSnapshot|waitFor|-u\b|--update-snapshots|coverageThreshold|seed|toBeDefined|toBeTruthy|toHaveBeenCalled" <files>`
4. **Order check.** write, for a fix of "passes alone, fails in the suite": reproduce with `bun test --randomize`, repeat the order with the `--seed` it prints, then fix the setup in the file (`BUN-TEST-09`).
5. **Prove it.**

   | Mode | Check | Passes when |
   | --- | --- | --- |
   | write | `bun test ./<path>.test.ts` for each changed file (the `./` makes it a path, `BUN-TEST-13`), then `scripts.typecheck`, else `bun check` | exit 0 |
   | write | each new test was seen red by its own assertion (`TEST-03`): before the code existed, or with the line it guards broken, then restored and compared with a copy (`cmp`). Inverting the assertion shows nothing: a hollow test fails too | seen once |
   | review | every finding has `file:line`, the quoted line, an ID | none without them |
   | review | `git status --short` now and at step 2 | the same |

   Cannot run: `Not run`. The full suite runs in CI (`TEST-08`).

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently, only in the suite or only in CI), the rule, and why.

### Discovery and runs

- **`BUN-TEST-01`** trap. Name test files `*.test.*`, `*_test.*`, `*.spec.*` or `*_spec.*`. Why: any other name never runs, and nothing warns.
- **`BUN-TEST-13`** trap. A filter that names a file starts with `./` or `/`; globs are never accepted. Why: without the prefix it matches any path containing the text.
- **`BUN-TEST-15`** decision. CI pins the Bun version (`oven-sh/setup-bun` with a fixed version or a version file). Why: runner flags and defaults change between minors, and `latest` breaks CI with no commit.

### Isolation and mocks

- **`BUN-TEST-02`** trap. Restore every `spyOn` (`mock.restore()` in `afterEach` or the preload, or `restoreMocks = true`). Why: the spy leaks into the next tests.
- **`BUN-TEST-03`** trap. `mock.restore()` never undoes `mock.module()`; register a module mock in the preload or treat it as global to the test process. Why: the module stays mocked for every later file, with no warning.
- **`BUN-TEST-04`** trap. A mock that must stop an import side effect (a connection, a listener, an env read at load) is registered in the preload. Why: mocking after the import cannot undo what already ran.
- **`BUN-TEST-09`** trap. A test that depends on state another file left moves that setup into its own file; `test.serial` does not fix it. Why: it passes in today's order and fails in tomorrow's; `--randomize` finds it, and a fixed `seed` in `bunfig.toml` hides it, since every run then has the same order.
- **`BUN-TEST-10`** trap. Under `--parallel`, derive a shared database, port or directory from `BUN_TEST_WORKER_ID`. Why: workers collide only on a busy runner.
- **`BUN-TEST-23`** trap. A `concurrent` test never shares mutable state with another test of its file; what needs order is `test.serial`. Why: interleaving changes with load.
- **`BUN-TEST-24`** trap. Keep preload setup idempotent and cheap, or keyed by worker. Why: under `--parallel` and `--isolate` its hooks wrap each file, not the run.

### Assertions

- **`BUN-TEST-05`** trap. CI never runs `-u` or `--update-snapshots`, and `__snapshots__/` is committed. Why: otherwise the snapshot records the regression instead of catching it.
- **`BUN-TEST-06`** trap. A test whose assertion sits in a `catch`, a callback or a branch declares `expect.assertions(n)` or `expect.hasAssertions()`. Why: otherwise it passes with no assertion run.
- **`BUN-TEST-11`** decision. A known bug is documented with `test.failing`, never `test.skip`. Why: `failing` turns red when the bug is fixed.
- **`BUN-TEST-17`** decision. Async tests use `async`/`await`; new code never takes `done`. Why: a `done` never called hangs until the timeout and fails for the wrong reason.
- **`BUN-TEST-18`** trap. `expectTypeOf` checks nothing at runtime; CI runs the type check as its own step. Why: a wrong type passes `bun test`.
- **`BUN-TEST-19`** trap. Snapshot an object with ids, dates or hashes through property matchers (`{ id: expect.any(String) }`). Why: otherwise it always fails and people run `-u` by reflex.

- **`BUN-TEST-35`** trap. A test asserts the value its title names; on what the code returns, never only `toBeDefined`, `toBeTruthy`, a field the behavior does not change, or how many times a spy was called. Why: it stays green with the rule removed, and the coverage report still counts the line.

### Time

- **`BUN-TEST-34`** trap. Reset the clock after each test that changes it: `setSystemTime()` with no argument, and `jest.useRealTimers()` after `jest.useFakeTimers()`, in `afterEach` or the preload. Why: a frozen date or fake timers stay on for the later tests of the same file, which then pass or fail by their position.
- **`BUN-TEST-21`** trap. An assertion on a formatted date or time sets `TZ` itself. Why: the runner's UTC holds only while the environment sets no `TZ`, so it fails on another machine.

### Components and waits

- **`BUN-TEST-25`** trap. Register the DOM (`GlobalRegistrator.register()`) in a first preload and load `@testing-library/*` in a second one; in a single file, load them with `await import()` after the registration. Why: Testing Library reads the globals when it loads, so queries fail.
- **`BUN-TEST-26`** trap. A file that renders calls `cleanup()` in `afterEach`, best in the preload. Why: the `document` is shared by the file's tests.
- **`BUN-TEST-30`** trap. Wait for what only the ready state shows (a heading, a real row, the loader gone), never for something the loading render already has. Why: the wait passes on the skeleton: green locally, red on a slow runner.
- **`BUN-TEST-31`** trap. A polling helper fails at its deadline with the last failure seen, as `waitFor` does. Why: a helper that returns silently moves the failure to the next assertion, with the wrong message.
- **`BUN-TEST-32`** decision. Never wait for a render, an effect or a hook with a fixed delay (`Bun.sleep`, `setTimeout`); wait on the condition. A delay that is the subject of the test stays, with a comment saying why.
- **`BUN-TEST-33`** trap. Wait for an effect that lands after the call returns (a log from a post-response hook, an event after the promise) before asserting on it; an absence assertion first proves the collection holds the entry it checks. Why: otherwise it passes on an empty collection.

### Coverage

- **`BUN-TEST-28`** trap. A project that gates coverage does it on `lines` and `functions`, never on `statements`; this skill adds no threshold the project did not decide. Why: `statements` is accepted and not enforced, and a number nobody chose is met with tests that prove nothing.

## Report

```text
bun-test <write|review>: <scope>: <n> files; bun <version>
Changed: <file:line> — <what> (<ID>)                     # write
Findings: <file:line> — <ID> — `<line>` — <what breaks>  # review, silent failures first
Pass: <file>                                             # review
Checks: <command> → <time, files, tests, pass, fail, skip>; Not run: <check, why>
Open: <questions; project rules that differ; code bugs the tests found>
```
