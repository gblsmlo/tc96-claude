---
titulo: Bun - Test
description: "The bun test runner in one doc: mental model, running and filtering, bunfig [test], writing and assertions, snapshots, mocks, time, lifecycle, isolation, DOM, coverage and CI, with the BUN-TEST rules."
defines: [BUN-TEST]
tags:
  - bun
  - testing
  - reference
  - agent-context
verificado-em: 2026-12-19
docs:
  - https://bun.com/docs/test
  - https://bun.com/docs/test/writing-tests
  - https://bun.com/docs/test/configuration
  - https://bun.com/docs/test/runtime-behavior
  - https://bun.com/docs/test/discovery
  - https://bun.com/docs/test/parallel
  - https://bun.com/docs/test/lifecycle
  - https://bun.com/docs/test/mocks
  - https://bun.com/docs/test/snapshots
  - https://bun.com/docs/test/dates-times
  - https://bun.com/docs/test/dom
  - https://bun.com/docs/test/code-coverage
  - https://bun.com/docs/test/reporters
  - https://bun.com/docs/guides/test/testing-library
  - https://bun.com/docs/guides/test/migrate-from-jest
  - https://bun.com/docs/guides/test/coverage-threshold
  - https://bun.com/reference/bun/test/jest
  - https://bun.com/reference/bun/test/vi
  - https://bun.com/blog/bun-v1.4
  - https://github.com/oven-sh/bun/issues/1825
---

# Bun - Test

The `bun test` runner: how it runs, how a test is written, and the 33 `BUN-TEST-*` rules.
Checked against the official pages listed above and against Bun 1.5.0 (`latest` on npm).
Runtime APIs outside tests (`Bun.file`, `Bun.serve`, `bun:sqlite`, `bun ci`) live in [Bun](bun.md).

## Contents

1. Mental model and what the runner imposes
2. Running tests: discovery, filters and `--changed`
3. Configuration: `bunfig.toml [test]`
4. Writing tests and assertions
5. Snapshots
6. Mocks and spies
7. Time: freezing, advancing and the timezone
8. Lifecycle hooks and the preload
9. Isolation, parallel runs, concurrency and shards
10. DOM and components
11. Coverage, reporters and CI
12. Decision trees: symptom to fix
13. Rules (`BUN-TEST-*`)
14. Verification notes
15. Skill contract

---

## 1. Mental model and what the runner imposes

Five statements about `bun test`. Most broken Bun suites violate one of them.

| # | Statement | What follows |
| --- | --- | --- |
| 1 | The runner is a mode of the runtime, not a separate tool | TypeScript, JSX, `paths` and `.env` already work; there is no `transform`. What the runtime does not resolve (a Vite plugin, `resolve.alias`) the test does not resolve either |
| 2 | By default every file runs in one process with one shared `globalThis` | state left by one file is visible in the next. Jest and Vitest isolate by default; Bun isolates with `--isolate` or `--parallel` (§ 9) |
| 3 | Green means "the assertions that ran passed", not that they ran | an `expect` in an unreached `catch`, a forgotten `await`, an `expectTypeOf` and a reflex `-u` all stay green (`BUN-TEST-06`, `BUN-TEST-18`, `BUN-TEST-05`) |
| 4 | A mock has a scope, and the three cleanups differ | `mock.restore()` does not remove `mock.module()` (`BUN-TEST-03`); a spy left in a shared global reaches the rest of the file (`BUN-TEST-02`) |
| 5 | Test configuration lives in `bunfig.toml`; the command carries what varies per run | plain `bun test` is what any person or agent runs first. If it fails without flags, the configuration is in the wrong place |

Jest gives isolation for free and charges in configuration and time. Bun gives speed and zero configuration and charges in state discipline.

### Vocabulary

| Term | Meaning in this doc |
| --- | --- |
| preload | script in `[test] preload` or `--preload`, evaluated before the test files |
| execution scope | what lives for the whole invocation: preload hooks, preload mocks |
| file scope | top-level `beforeAll`, module state. Reset between files only under `--isolate` |
| isolation | a new `globalThis` per file (`--isolate`, implied by `--parallel`) |
| worker | process that receives files under `--parallel`, identified by `BUN_TEST_WORKER_ID` |
| concurrency | tests of the same file overlapping on one thread (`test.concurrent`). It is not parallelism |
| shard | deterministic slice of the suite for one CI machine (`--shard=i/n`) |
| false positive | a green test whose assertion did not execute |

### Imports and boundaries

```ts
import {
  test, it, describe, expect,
  beforeAll, beforeEach, afterEach, afterAll, onTestFinished,
  mock, spyOn, jest, vi,
  setSystemTime, expectTypeOf,
} from "bun:test";
```

The same names exist as globals. Importing them keeps the file valid under a type check without a global declaration, and shows in review that this `mock` is the runner's.

| Boundary | Behavior |
| --- | --- |
| `import … from "@jest/globals"` | rewritten to `bun:test` |
| `import … from "vitest"` | a built-in module that behaves like Vitest: `done` becomes the test context, `afterEach` runs in reverse order, `clearMocks` is on (§ 14) |
| `jest.*`, `vi.*` | compatibility objects (§ 6, § 7) |
| `document`, `window` | absent by default; `[test] environment` or a preload brings them (§ 10) |
| `vite.config.ts`, `vitest.config.ts`, `jest.config.js` | not read. The equivalent is `[test]` in `bunfig.toml` (§ 3) |

### Environment the runner sets

| Variable | Value | Condition |
| --- | --- | --- |
| `NODE_ENV` | `"test"` | not already set in the environment or a loaded `.env` |
| `TZ` | `Etc/UTC` | `TZ` not already set |
| `import.meta.env.MODE` | `"test"` | set by `bun test` |
| `import.meta.env.DEV` / `PROD` | `true` / `false` (`false` / `true` with `NODE_ENV=production`) | set by `bun test` |
| `import.meta.env.SSR` | `true`, `false` while a `document` exists | set by `bun test` |
| `import.meta.env.BASE_URL` | `"/"` | set by `bun test` |

```bash
NODE_ENV=development bun test      # explicit override
TZ=America/Sao_Paulo bun test      # run the suite in a local timezone
```

### Exit code

| Code | When |
| --- | --- |
| `0` | every test passed and no unhandled error appeared |
| `1` | a test failed, or an unhandled error or rejection happened between tests |

An unhandled error outside any test (a `setInterval` firing after the last hook, a listener that rejects) turns the run red with every test green. A `process.on("unhandledRejection")` handler in a test turns that signal into silence.

Reference: https://bun.com/docs/test, https://bun.com/docs/test/runtime-behavior, https://bun.com/docs/test/writing-tests#importing-from-vitest

---

## 2. Running tests: discovery, filters and `--changed`

| I need | Command |
| --- | --- |
| Everything discovery finds | `bun test` |
| Files whose path contains a word | `bun test orders api` (path substring, not glob) |
| One file | `bun test ./src/orders.test.ts` (`BUN-TEST-13`) |
| Tests by name | `bun test -t "computes shipping"` (regex) |
| Only what `test.only` marks | `bun test --only` (`BUN-TEST-08`) |
| The `test.todo` tests | `bun test --todo` |
| Only the tests the diff reaches | `bun test --changed`, `bun test --changed=main` |
| Re-run on save | `bun test --watch` |
| Expose order dependency | `bun test --randomize`, then `bun test --seed <n>` |
| Catch a flaky test | `bun test --rerun-each 20` |
| Stop early | `bun test --bail` (after 1 failure), `--bail=5` |
| Debug one test | `bun test -t "name" --inspect-brk` |
| Type-check before running | `bun test --check` |
| Less output | `--dots`, `--only-failures`, or `CLAUDECODE=1` / `AGENT=1` in the environment |
| A file list too long for the shell | `bun test --files-from ./list.txt` |

### Discovery: what enters the suite

`bun test` scans the working directory recursively for four patterns, with any of the extensions `js jsx ts tsx mjs cjs mts cts`:

- `*.test.*`
- `*_test.*`
- `*.spec.*`
- `*_spec.*`

It skips `node_modules`, hidden directories and files without a JavaScript-like loader. A file outside the patterns (`orders.tests.ts`, `orders-test.ts`, `testOrders.ts`) does not run and nothing warns (`BUN-TEST-01`).

| Option | Where | Cut |
| --- | --- | --- |
| `root` | `bunfig.toml` | where the scan starts (structural: a package, `src`) |
| `pathIgnorePatterns` | `bunfig.toml`, `--path-ignore-patterns` | globs pruned from discovery (by category: fixtures, an e2e suite) |

```toml
[test]
root = "src"
pathIgnorePatterns = ["**/fixtures/**", "**/*.e2e.test.ts"]
```

### Filters: what runs in this invocation

- **Positional argument.** Matches a piece of the path: `bun test utils` runs `src/utils/string.test.ts` and `lib/utils/array_test.js`. A glob is not supported. A path to one file starts with `./` or `/`; without the prefix it is a substring that can match two files (`BUN-TEST-13`).
- **`-t` / `--test-name-pattern`.** A regex against the test name prefixed by the labels of its `describe` blocks, joined by spaces. `test("adds correctly")` inside `describe("Math")` is matched against `"Math adds correctly"`. A `describe` label is therefore an address: a generic one (`"tests"`) helps nobody filter.
- **`--only`.** Runs the tests marked `test.only` / `describe.only`. Do not commit `.only` (`BUN-TEST-08`, and § 14 for what the binary does without the flag).
- **`--todo`.** Runs the `test.todo` tests. A failing todo is not an error; a todo that passes is reported as a failure, to force removing the mark.
- **`--changed[=<ref>]`.** Runs the test files whose import graph reaches a file git reports as changed, against the working tree or a branch or commit. It speeds up the edit loop and the PR job. It is not a merge gate: the import graph does not see an environment variable, a migration, a fixture or execution order.

```bash
bun test --changed --watch     # edit loop: only what the diff affects
bun test --changed=main        # pre-commit or fast PR job
```

### Flags by symptom

| Symptom | Flag | Why this one |
| --- | --- | --- |
| passes alone, fails in the suite | `--randomize`, then `--seed <n>` | exposes order dependency and reproduces it. `--seed` alone implies `--randomize` |
| fails once in twenty runs | `--rerun-each 20` | repeats each file until the failure shows |
| slow CI where the first failure decides | `--bail` | skips files that cannot change the result |
| a test with real network instability | `{ retry: N }` on that test | a global `--retry` also hides the tests that were right to fail |
| debug one test | `-t "name"` + `--inspect-brk` | no file edit, no `.only` left behind |
| a legitimately slow test | third argument of `test` | a high global `--timeout` loosens every test |

`--watch` restarts the process on save; `--hot` keeps state between runs. For tests `--watch` fits better, because kept state is what a suite tries to avoid.

### Scripts a project needs

```json
{
  "scripts": {
    "test": "bun test",
    "test:watch": "bun test --watch",
    "test:changed": "bun test --changed --watch",
    "test:ci": "bun test --parallel --coverage --reporter=junit --reporter-outfile=./junit.xml",
    "typecheck": "tsc --noEmit"
  }
}
```

- `test` has no flag: everything it needs is in `bunfig.toml`.
- `test:changed` is the edit loop, not the verification.
- `test:ci` carries `--parallel`, the run where per-file isolation matters (§ 9).
- `typecheck` is its own step: `bun test` checks no types (`BUN-TEST-18`).

Reference: https://bun.com/docs/test/discovery, https://bun.com/docs/test, https://bun.com/docs/test/writing-tests, https://bun.com/blog/bun-v1.4

---

## 3. Configuration: `bunfig.toml [test]`

| I need | Key |
| --- | --- |
| Limit where tests are found | `root`, `pathIgnorePatterns` |
| Global setup, mocks, matchers, DOM | `preload` |
| A DOM in every file | `environment` |
| Random but reproducible order | `randomize = true` + `seed` (`BUN-TEST-14`) |
| Restore spies before every test without a hook | `restoreMocks = true` |
| Coverage by default, with a gate | `coverage`, `coverageReporter`, `coverageThreshold` (§ 11) |

| Key | Default | What it does |
| --- | --- | --- |
| `root` | working directory | directory the runner scans |
| `preload` | — | scripts loaded before the test files (array) |
| `pathIgnorePatterns` | — | globs removed from discovery |
| `environment` | `"node"` (no DOM) | `"happy-dom"` or `"jsdom"`; the package is installed separately (§ 10) |
| `globals` | `"bun"` | `"vitest"` makes every file take its globals from `"vitest"` |
| `smol` | `false` | lower memory use |
| `concurrentTestGlob` | — | files matching the glob run as under `--concurrent` |
| `randomize` | `false` | random order |
| `seed` | — | seed for a reproducible order; takes effect with `randomize = true` |
| `retry` | `0` | default retry for every test; `{ retry: N }` on a test overrides it |
| `rerunEach` | — | runs each file N times |
| `restoreMocks`, `mockReset`, `clearMocks`, `unstubEnvs`, `unstubGlobals` | `false` (`clearMocks` is on for tests from `"vitest"`) | cleanup before each test and each retry, ahead of `beforeEach` |
| `coverage` | `false` | coverage on by default |
| `coverageReporter` | `["text"]` | `text` and/or `lcov` |
| `coverageDir` | `"coverage"` | output directory |
| `coverageSkipTestFiles` | `true` | leaves test files out of the report |
| `coverageThreshold` | — | fraction `0.0`–`1.0`, scalar or `{ lines, functions }` (§ 11) |
| `coveragePathIgnorePatterns` | — | globs left out of the coverage calculation |
| `coverageIgnoreSourcemaps` | `false` | reports transpiled lines; a debugging aid |
| `[test.reporter] junit` | — | path of the JUnit XML (§ 11) |
| `[test.reporter] junitSuites` | `"nested"` | `"flat"` for tools that read only top-level test cases |

```toml
# bunfig.toml
[test]
root = "src"
preload = ["./test/happydom.ts", "./test/setup.ts"]
pathIgnorePatterns = ["**/fixtures/**"]
coverage = true
coverageReporter = ["text", "lcov"]
coverageThreshold = { lines = 0.85, functions = 0.85 }

# outside [test]: applies to every run of the runtime
loader = { ".css" = "text" }
define = { "process.env.FEATURE_X" = "\"off\"" }
```

- A command-line option wins over the file: `coverage = true` for CI, and a local run without coverage still works.
- `seed` without `randomize = true` does nothing and nothing warns; the order stays the discovery order (`BUN-TEST-14`). On the command line, `--seed` implies `--randomize`.
- Runtime flags that also apply in tests: `--define`, `--loader`, `--tsconfig-override`, `--env-file`, `--preload`, `--smol`. Their usual home is `bunfig.toml`.

Reference: https://bun.com/docs/test/configuration

---

## 4. Writing tests and assertions

### 4.1 `test`, `describe` and async tests

```ts
import { describe, expect, test } from "bun:test";
import { shipping } from "./shipping";
import { orders } from "./orders";

test("adds two integers", () => {
  expect(2 + 2).toBe(4);
});

describe("shipping calculator", () => {
  test("charges by weight band", () => {
    expect(shipping({ grams: 1200 })).toBe(2490);
  });
});

test("finds the order", async () => {
  const order = await orders.find("o-1");
  expect(order.status).toBe("paid");
});
```

- `it` is an alias of `test`. A `describe` label becomes part of the name `-t` matches (§ 2).
- An async test is `async`/`await` (`BUN-TEST-17`). A test that declares a `done` parameter and does not call it hangs until the timeout and fails for the wrong reason.

### 4.2 Effects that land after the call returns

`await` covers what the awaited call does. It does not cover work scheduled for later: a log written after the response is sent, an event emitted after the promise resolves. On a fast machine that work lands before the next line; on a slower CI runner it often does not.

| Tempting repair | What it does |
| --- | --- |
| `await Bun.sleep(20)` | guesses how long the slowest runner needs; slow everywhere, still wrong on the slowest (`BUN-TEST-32`) |
| no wait, then `not.toContain(secret)` | passes on an empty collection (`BUN-TEST-33`) |
| wait for this call's entry, then assert | the fix |

```ts
import { expect, test } from "bun:test";
import { waitUntil } from "../test/support/wait-until";
import { app, logs } from "./app";

test("the request log does not leak the title", async () => {
  const secret = "s3cr3t-title";
  const res = await app.handle(
    new Request("http://localhost/threads", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ title: secret }),
    }),
  );
  expect(res.status).toBe(201);

  // The log is written after the response: wait for this request's entry first.
  await waitUntil(() => expect(logs.some((entry) => entry.path === "/threads")).toBe(true));
  expect(JSON.stringify(logs)).not.toContain(secret);
});
```

`waitUntil` is the suite's polling helper (§ 10.4). The built-in `await expect.poll(() => logs.some((e) => e.path === "/threads")).toBe(true)` does the same wait and rejects with the last failure at its `timeout` (default 1000 ms, `interval` 50 ms). A delay that is the subject of the test (simulated latency, the order of two events) stays, with a comment saying why.

### 4.3 Timeout, `retry` and `repeats`

```ts
import { expect, test } from "bun:test";
import { slowOperation } from "./slow-operation";

test("slow operation", async () => {
  expect(await slowOperation()).toBe(42);
}, 500); // third argument: timeout in ms

test("unstable third-party endpoint", async () => {
  const res = await fetch("https://example.com/api");
  expect(res.ok).toBe(true);
}, { retry: 3 });

test("stays stable", () => {
  expect(Math.random()).toBeLessThan(1);
}, { repeats: 20 }); // 21 runs: 1 + 20
```

- Default timeout 5000 ms, per test (third argument), per run (`--timeout`) or `jest.setTimeout()`.
- A timeout throws an uncatchable exception, and Bun kills child processes the test started with `Bun.spawn`, `Bun.spawnSync` or `node:child_process`.
- `repeats: N` runs N+1 times. `retry` and `repeats` on the same test is invalid (`BUN-TEST-16`).

| Situation | Use | Avoid |
| --- | --- | --- |
| declared external instability | `{ retry: N }` on the test | global `--retry` |
| suspected flakiness to investigate | `{ repeats: 20 }` or `--rerun-each` | `retry`, which hides what you want to see |
| legitimately slow operation | explicit third argument | a high global `--timeout` |
| a test that "sometimes hangs" | look for a missing `await` or an uncalled `done` | timeout `0` in CI, which trades a failure for a hung job |

### 4.4 Modifiers and what each one tells the reader

| Modifier | Mechanics | What it tells whoever reads the report |
| --- | --- | --- |
| `test.skip` | does not run | nothing; the test disappears |
| `test.todo` | does not run; under `--todo` it runs and fails if it passes | "this still has to be written" |
| `test.failing` | inverts the result: a failure passes, a pass fails | "known bug; tell me when it is fixed" (`BUN-TEST-11`) |
| `test.only` | selects marked tests for `bun test --only` | nothing in CI; a local debugging tool (`BUN-TEST-08`) |
| `test.if(cond)` | runs when `cond` is truthy | "valid only on this platform or flag" |
| `test.skipIf(cond)` / `test.todoIf(cond)` | skips / marks todo conditionally | "invalid for this target" / "planned, not done" |
| `test.concurrent` | overlaps with other concurrent tests of the file | "shares no state" (`BUN-TEST-23`) |
| `test.serial` | opts out of `--concurrent` | "depends on order or shared state" |

- `describe` takes the same qualifiers (`describe.only`, `describe.skipIf`, `describe.each`, `describe.concurrent`).
- Modifiers chain in any order: `test.skipIf(isWindows).failing(...)`, `test.failing.each([...])(...)`. `skip` wins over `todo`, and `todo` wins over `failing`.

```ts
import { expect, test } from "bun:test";

// Known floating-point behavior: this test turns red the day it starts passing.
test.failing("exact decimal sum", () => {
  expect(0.1 + 0.2).toBe(0.3);
});
```

`test.skip` removes a known bug from the report; on the day the bug is fixed by accident nothing warns. `test.failing` keeps it running and breaks the build of the commit that fixes it, so the mark gets removed. `skip` fits a deactivation with a date in the comment.

### 4.5 `test.each`: a table of cases

```ts
import { expect, test } from "bun:test";
import { shipping } from "./shipping";

test.each([
  [1, 2, 3],
  [3, 4, 7],
])("sum(%p, %p) = %p", (a, b, expected) => {
  expect(a + b).toBe(expected);
});

test.each([
  { grams: 500, cents: 1490 },
  { grams: 12000, cents: 4990 },
])("shipping for $grams g is $cents", ({ grams, cents }) => {
  expect(shipping({ grams })).toBe(cents);
});
```

An array row becomes separate arguments; an object row becomes one argument. Destructuring an object row as an array leaves the parameters `undefined`, not a type error.

| Token in the title | Prints |
| --- | --- |
| `%p` | pretty-format |
| `%s` / `%d` / `%i` / `%f` | string / number / integer / float |
| `%j` | JSON |
| `%o`, `%O` | object |
| `%#` / `%$` | index / case number (index + 1) |
| `%%` | a literal `%` |
| `$name`, `$user.name`, `$#` | a property of an object row, its index |

`each` fits when the body is identical and only data changes. A body full of `if` per row reads better as separate tests.

### 4.6 Matchers: the three choices that matter

The full catalog with status is on the writing-tests page; it covers equality, presence, strings and arrays, objects, numbers, `toThrow`, `resolves`/`rejects`, mock calls and results, snapshots and utilities (`expect.extend`, `expect.any`, `expect.toSatisfy`, `expect.soft`, `expect.poll`, `expect.addEqualityTesters`). Jest compatibility is not total; check a matcher before relying on it.

| Matcher | Compares | Use when |
| --- | --- | --- |
| `.toBe` | identity (`Object.is`) | a primitive, or when the reference itself is the claim |
| `.toEqual` | structure, recursively; ignores `undefined` properties | the normal case for objects and arrays |
| `.toStrictEqual` | structure plus class and `undefined` properties | the exact shape is the contract (serialization, API) |

`expect({ a: 1, b: undefined }).toEqual({ a: 1 })` passes; with `toStrictEqual` it fails.

```ts
import { expect, test } from "bun:test";
import { ChargeDeclined, ValidationError, charge, validate } from "./checkout";

const invalidOrder = { id: "o-9", zip: "" };

test("rejects an invalid order", async () => {
  expect(() => validate(invalidOrder)).toThrow(ValidationError);
  expect(() => validate(invalidOrder)).toThrow(/zip/i);
  await expect(charge(invalidOrder)).rejects.toThrow(ChargeDeclined);
});
```

`.toThrow()` with no argument accepts any error, including the `TypeError` of a broken call. For an async function, `.rejects` replaces `try/catch`.

### 4.7 Assertion counting

```ts
import { expect, test } from "bun:test";
import { ChargeDeclined, charge } from "./checkout";
import { upload } from "./upload";

test("propagates the gateway error", async () => {
  expect.assertions(1); // exactly one assertion runs
  try {
    await charge({ id: "o-9", zip: "" });
  } catch (error) {
    expect(error).toBeInstanceOf(ChargeDeclined);
  }
});

test("reports progress", async () => {
  expect.hasAssertions(); // at least one assertion runs
  await upload(new Blob(["data"]), (percent) => {
    expect(percent).toBeGreaterThanOrEqual(0);
  });
});
```

Without `expect.assertions(1)` the first test passes when `charge` does not throw: the `catch` does not run and the runner cannot know an assertion was missing. Any `expect` inside a `catch`, callback or `if` needs the count (`BUN-TEST-06`).

### 4.8 Custom matchers with `expect.extend`

```ts
// test/matchers.ts — listed in [test] preload
import { expect } from "bun:test";

expect.extend({
  toBeCents(received: unknown) {
    const pass = Number.isInteger(received) && (received as number) >= 0;
    return {
      pass,
      message: () => `expected a non-negative integer in cents, received ${JSON.stringify(received)}`,
    };
  },
});
```

A custom matcher pays off when the same composite assertion repeats and the default message does not say what is wrong: `expect(total).toBeCents()` fails in domain terms. The same mechanism registers the `@testing-library/jest-dom` matchers (`BUN-TEST-12`, § 10).

### 4.9 `expectTypeOf` checks nothing at runtime

```ts
import { expectTypeOf } from "bun:test";

function greet(name: string): string {
  return `Hello ${name}`;
}

expectTypeOf<string>().toEqualTypeOf<string>();
expectTypeOf(greet).parameters.toEqualTypeOf<[string]>();
expectTypeOf(Promise.resolve(42)).resolves.toBeNumber();
```

The API matches Vitest's and is a no-op in `bun test`: a file of `expectTypeOf` passes without checking a type. The check is a type-check step (`tsc --noEmit`, or `bun test --check`, which type-checks the test files and their imports and runs no test on a type error) (`BUN-TEST-18`).

Reference: https://bun.com/docs/test/writing-tests, https://bun.com/docs/guides/test/timeout, https://bun.com/docs/guides/test/todo-tests, https://github.com/oven-sh/bun/issues/1825

---

## 5. Snapshots

| I need | API |
| --- | --- |
| A large payload compared with a stored copy | `toMatchSnapshot()` → `__snapshots__/<file>.snap` |
| A small value visible next to the assertion | `toMatchInlineSnapshot()` → written into the test file |
| An error message | `toThrowErrorMatchingSnapshot()` / `toThrowErrorMatchingInlineSnapshot()` |
| Output kept as a real file (HTML, SQL) | `toMatchFileSnapshot("./snapshots/page.html")` |
| A field that changes every run | property matchers (`BUN-TEST-19`) |
| A custom printed form for a type | `expect.addSnapshotSerializer()` |

```ts
import { expect, test } from "bun:test";
import { buildPayload, createUser } from "./checkout";

test("serializes the order for the gateway", () => {
  expect(buildPayload({ id: "o-1", cents: 1990 })).toMatchSnapshot();
});

test("snapshots a user without its generated fields", () => {
  expect(createUser("ana")).toMatchSnapshot({
    id: expect.any(String),
    createdAt: expect.any(String),
  });
});
```

```
project/
├── order.test.ts
└── __snapshots__/
    └── order.test.ts.snap
```

- Without property matchers, a random `id` or a `new Date()` fails every run, and the team learns to run `-u` by reflex (`BUN-TEST-19`).
- `bun test -u` (`--update-snapshots`) is for a person who changed the output on purpose and reads the diff. In the CI command it records whatever the code produces, regression included (`BUN-TEST-05`).
- `__snapshots__/` is versioned (`BUN-TEST-05`). In CI, Bun does not write new snapshots unless `--update-snapshots` is passed.
- A serializer is a `pretty-format` plugin; Jest and Vitest serializers work. One added in a test file lasts until the file ends; one added in a preload applies to every file after it.

Reference: https://bun.com/docs/test/snapshots, https://bun.com/docs/guides/test/update-snapshots

---

## 6. Mocks and spies

| I need | API | Scope and price |
| --- | --- | --- |
| A dependency the code receives (parameter, constructor) | pass a double | none; no restoration (preferred) |
| A fabricated function I can inspect | `mock(fn)` (`jest.fn`, `vi.fn`) | the variable's lifetime |
| To observe or replace a method of an object I hold | `spyOn(obj, "method")` | restoration is the test's job (`BUN-TEST-02`) |
| To replace an imported module | `mock.module(path, factory)` | the test file, or every file when made in a preload (`BUN-TEST-03`) |
| To stop a module's import side effect | `mock.module` in a preload, or a hoisted `vi.mock` / `jest.mock` | `BUN-TEST-04` |

```ts
import { afterEach, expect, mock, spyOn, test } from "bun:test";
import { OrderRepository } from "./order-repository";
import { chargeWithRetry } from "./charge-with-retry";

afterEach(() => {
  mock.restore();
});

test("quotes shipping for a zip code", async () => {
  const fetchQuote = mock(async (zip: string) => ({ zip, cents: 1990 }));

  await fetchQuote("01310-100");

  expect(fetchQuote).toHaveBeenCalledTimes(1);
  expect(fetchQuote.mock.lastCall).toEqual(["01310-100"]);
});

test("replaces a repository method", async () => {
  const repo = new OrderRepository();
  spyOn(repo, "find").mockResolvedValue({ id: "o-1", status: "paid" });

  expect(await repo.find("o-1")).toEqual({ id: "o-1", status: "paid" });
});

test("retries once after a timeout", async () => {
  const charge = mock<() => Promise<string>>();
  charge.mockRejectedValueOnce(new Error("timeout")).mockResolvedValue("approved");

  expect(await chargeWithRetry(charge)).toBe("approved");
  expect(charge).toHaveBeenCalledTimes(2);
});
```

`spyOn` without a replacement keeps the original method running and records calls. The `…Once` methods script a sequence, which is how a retry is tested without real time.

### Mock surface

| Property / method | Gives |
| --- | --- |
| `.mock.calls`, `.mock.lastCall` | arguments per call, the last call's arguments |
| `.mock.results`, `.mock.settledResults` | return values; resolved or rejected values |
| `.mock.instances`, `.mock.contexts` | `this` per call |
| `.mockImplementation(fn)` / `.mockImplementationOnce(fn)` | implementation, permanent / next call |
| `.mockReturnValue(v)` / `.mockReturnValueOnce(v)` | return value |
| `.mockResolvedValue(v)` / `.mockRejectedValue(e)` (and `…Once`) | resolved / rejected promise |
| `.mockThrow(v)` / `.mockThrowOnce(v)` | throws |
| `.mockClear()` / `.mockReset()` / `.mockRestore()` | clear history / also drop the implementation / restore the original |

### The three cleanups

| Call | Clears history | Drops `mockReturnValue` / `mockImplementation` | Restores a spy's original | Removes `mock.module()` |
| --- | --- | --- | --- | --- |
| `mock.clearAllMocks()` | yes | no | no | no |
| `jest.resetAllMocks()` | yes | yes | no | no |
| `mock.restore()` | yes | yes | yes | no |

- Mocks made with `vi.fn()` / `vi.spyOn()` follow Vitest: `vi.resetAllMocks()` returns a `vi.fn(impl)` to `impl` and a `vi.spyOn` spy to the original method.
- The usual default is one hook in the preload, so a new file written without reading this section still restores its spies (`BUN-TEST-02`). `restoreMocks = true` in `[test]` does the same before each test.
- At the end of each test file Bun restores the spies still active and clears recorded calls; implementations set with `mockReturnValue()` stay. Spies and mocks made in a preload are not restored.

```ts
// test/setup.ts — [test] preload = ["./test/setup.ts"]
import { afterEach, mock } from "bun:test";

afterEach(() => {
  mock.restore();
});
```

### Module mocks: scope and the side effect that already ran

- `mock.module()` works for `import` and `require`; the specifier resolves like an import (relative path, absolute path or package name).
- It updates a module already imported: live bindings change in every importer. The original module was already evaluated, so its side effects (a connection, a listener, a top-level env read) already happened (`BUN-TEST-04`).
- `mock.restore()` does not remove it (`BUN-TEST-03`). A module mock made in a test file is removed when that file ends; one made in a preload applies to every file.
- Top-level `vi.mock()` and `jest.mock()` are hoisted above the file's imports; `mock.module()`, `vi.doMock()` and `jest.doMock()` run where they are written.

```toml
# bunfig.toml
[test]
preload = ["./test/mocks/payment-gateway.ts", "./test/setup.ts"]
```

```ts
// test/mocks/payment-gateway.ts — runs before any test file
import { mock } from "bun:test";

mock.module("../../src/payment-gateway", () => ({
  charge: mock(async () => ({ status: "approved" as const })),
}));
```

```ts
// the same mock, hoisted, in one test file
import { expect, test, vi } from "bun:test";
import { charge } from "./payment-gateway";

const mocks = vi.hoisted(() => ({
  charge: vi.fn(async () => ({ status: "approved" as const })),
}));

vi.mock("./payment-gateway", () => ({ charge: mocks.charge }));

test("charges through the mocked gateway", async () => {
  expect(await charge({ id: "o-1" })).toEqual({ status: "approved" });
  expect(mocks.charge).toHaveBeenCalledTimes(1);
});
```

### The alternative that needs no module mock

```ts
import { expect, mock, test } from "bun:test";
import { createOrderService } from "./order-service";

test("pays the order with an injected gateway and clock", async () => {
  const service = createOrderService({
    gateway: { charge: mock(async () => ({ status: "approved" as const })) },
    now: () => new Date("2026-01-01T00:00:00Z"),
  });

  const paid = await service.pay({ id: "o-1" });

  expect(paid.status).toBe("approved");
  expect(paid.paidAt.toISOString()).toBe("2026-01-01T00:00:00.000Z");
});
```

```ts
// order-service.ts
export function createOrderService(deps: { gateway: Gateway; now: () => Date }) {
  return {
    async pay(order: Order) {
      const result = await deps.gateway.charge(order);
      return { ...order, paidAt: deps.now(), status: result.status };
    },
  };
}
```

A double passed as a parameter has no global scope to leak. A module mocked by three test files is a sign the dependency wanted to be a parameter.

### `vi` for those arriving from Vitest

| Vitest | In `bun:test` | Difference that matters |
| --- | --- | --- |
| `vi.fn()`, `vi.spyOn()` | same, or `mock()`, `spyOn()` | — |
| `vi.mock(path, factory)` | same; native form `mock.module()` | `vi.mock` is hoisted, `mock.module` is not |
| `vi.clearAllMocks()` | `mock.clearAllMocks()` | see the cleanup table |
| `vi.restoreAllMocks()` | `mock.restore()` | does not remove module mocks |
| `vi.useFakeTimers()` | same, or `jest.useFakeTimers()` | the `Date` constructor is not swapped (§ 7) |
| `vi.setSystemTime()` | same, or `setSystemTime()` | — |

Reference: https://bun.com/docs/test/mocks, https://bun.com/docs/guides/test/mock-functions, https://bun.com/docs/guides/test/spy-on, https://bun.com/reference/bun/test/vi

---

## 7. Time: freezing, advancing and the timezone

Two distinct needs, and distinct APIs:

| I need | API |
| --- | --- |
| A fixed date (`new Date()`, `Date.now()`, `Intl.DateTimeFormat`) | `setSystemTime(date)` |
| To make time pass (`setTimeout`, `setInterval`, debounce, polling) | `jest.useFakeTimers()` + `jest.advanceTimersByTime(ms)` |
| Both | `jest.useFakeTimers()` + `setSystemTime(date)`, then advance |
| A formatted date that holds on any machine | `TZ=…` on the command, or `process.env.TZ` in the test (`BUN-TEST-21`) |

```ts
import { afterEach, expect, jest, setSystemTime, test } from "bun:test";
import { debounce } from "./debounce";
import { pay } from "./pay";

afterEach(() => {
  setSystemTime(); // no argument: back to the real clock
  jest.useRealTimers();
});

test("marks the order with the payment date", () => {
  setSystemTime(new Date("2026-01-01T00:00:00.000Z"));
  expect(pay({ id: "o-1" }).paidAt.toISOString()).toBe("2026-01-01T00:00:00.000Z");
});

test("debounce fires once after 300 ms", () => {
  jest.useFakeTimers();
  const callback = jest.fn();
  const send = debounce(callback, 300);

  send();
  send();
  send();
  expect(callback).not.toHaveBeenCalled();

  jest.advanceTimersByTime(300);
  expect(callback).toHaveBeenCalledTimes(1);
});
```

The restore sits in `afterEach`, so a failing assertion cannot leave a frozen clock or fake timers for the next test. A fixed date and fake timers are different needs: one sets what time it is, the other decides whether time moves.

### The difference from Jest that changes the code

- `useFakeTimers()` in `bun:test` does not swap the `Date` constructor (`Date === Date` before and after), which avoids Jest's `Date !== Date` class of bug.
- Under fake timers, `Date`, `performance.now()` and `process.hrtime()` read the fake clock. `jest.useFakeTimers()` starts that clock at the real time, so it moves only when the test advances it but does not pin a date. A fixed date is `setSystemTime` (`BUN-TEST-20`), or the `{ now }` option.
- `jest.now()` returns the mocked timestamp; `jest.setSystemTime` and `vi.setSystemTime` are the same function as `setSystemTime`.

| Function | Does |
| --- | --- |
| `advanceTimersByTime(ms)` | advances the clock and runs the timers that come due |
| `advanceTimersToNextTimer(steps)` | jumps to the next timer, `steps` times |
| `runOnlyPendingTimers()` | runs what is pending now |
| `runAllTimers()` | runs timers until none is left (throws past a loop limit) |
| `getTimerCount()` / `clearAllTimers()` | counts / removes pending fake timers |
| `useRealTimers()` | restores real functions and clocks, drops pending fake timers |
| `advanceTimersByTimeAsync(ms)` and the other `…Async` forms | also let promise jobs run, for timers scheduled after an `await` |

- A zero-delay fake `setTimeout` is due at once: `advanceTimersByTime(0)` runs it without moving the clock.
- `Bun.sleep()` and `AbortSignal.timeout()` follow the fake clock while `setTimeout` is faked.
- Bun restores real timers and the real time at the end of each test file. Fake timers or a system time set at the top level of a preload persist from file to file.
- `@testing-library/dom` advances fake timers while it waits when a global `jest` exists, so `useFakeTimers` works in a component test with debounce.

### Timezone

```ts
import { afterEach, expect, test } from "bun:test";

afterEach(() => {
  delete process.env.TZ; // back to UTC
});

test("offset in São Paulo", () => {
  process.env.TZ = "America/Sao_Paulo";
  expect(new Date("2026-07-01T00:00:00.000Z").getTimezoneOffset()).toBe(180);
  expect(new Intl.DateTimeFormat().resolvedOptions().timeZone).toBe("America/Sao_Paulo");
});
```

```bash
TZ=America/Sao_Paulo bun test ./src/report.test.ts
```

The runner's `Etc/UTC` makes a suite deterministic on every machine that leaves `TZ` unset, and leaves a hidden dependency on that. Unlike Jest, the timezone changes take effect immediately and several times in one run, so one file can assert two zones (`BUN-TEST-21`).

Reference: https://bun.com/docs/test/dates-times, https://bun.com/docs/guides/test/mock-clock, https://bun.com/reference/bun/test/jest

---

## 8. Lifecycle hooks and the preload

| I need | Hook |
| --- | --- |
| Setup and teardown around each test | `beforeEach` / `afterEach` |
| Setup once for a file or a `describe` | `beforeAll` / `afterAll` declared there |
| Setup for the whole run | the hook in a preload (and see `--parallel` below) |
| Cleanup next to the resource one test creates | `onTestFinished` (`BUN-TEST-22`) |

The scope of a hook is the place it is declared:

| Scope | Who lives in it | Reset |
| --- | --- | --- |
| test | `beforeEach`/`afterEach`, `onTestFinished` | every test |
| file | top-level `beforeAll`/`afterAll`, module state | between files only under `--isolate` (implied by `--parallel`) |
| execution | hooks and mocks in a preload | not within one invocation |

Order for one test in a file with an outer and an inner `describe`:

```
1. beforeAll  file         7. afterEach inner
2. beforeAll  outer        8. afterEach outer
3. beforeAll  inner        9. afterAll  inner
4. beforeEach outer       10. afterAll  outer
5. beforeEach inner       11. afterAll  file
6. test body
```

`before*` runs outside in and `after*` inside out: a database in the file's `beforeAll`, a transaction in the `describe`'s `beforeEach`, a rollback in `afterEach`. The official docs also list `aroundEach` and `aroundAll`, which wrap tests in a function (a transaction, a tracing span).

- A `beforeAll` that throws skips every test in its scope. The report shows skips, not failures; give environment-dependent setup an explicit error message.
- `onTestFinished` runs after all `afterEach` of one test and is not supported in a concurrent test (`BUN-TEST-22`).

```ts
import { expect, onTestFinished, test } from "bun:test";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";

test("writes the export file", async () => {
  const dir = await mkdtemp(join(tmpdir(), "orders-"));
  onTestFinished(() => rm(dir, { recursive: true, force: true }));

  const file = join(dir, "export.csv");
  await Bun.write(file, "id\n1\n");
  expect(await Bun.file(file).exists()).toBe(true);
});
```

### The preload under `--parallel`

In a plain run, a `beforeAll` in a preload runs once for the run. Under `--parallel` (and `--isolate`), preload-level `beforeAll`/`afterAll` wrap every file, because a worker does not know which file is its last. Fifty files bring up fifty servers, likely on the same port (`BUN-TEST-24`).

| Way out | How | Cost |
| --- | --- | --- |
| per file, isolated | keep it in the preload, derive port, database or directory from `BUN_TEST_WORKER_ID` | repeated startup, no collision; it scales |
| idempotent and cheap | `globalThis.__server ??= start()` | works under `--no-isolate`, not under `--isolate`, which wipes the global |
| outside the runner | `docker compose up` or a CI service before `bun test`; the preload connects | more infrastructure, no surprise |

```ts
// test/setup.ts — [test] preload; one port per worker
import { afterAll, beforeAll } from "bun:test";

const port = 3100 + Number(process.env.BUN_TEST_WORKER_ID ?? "1");
let server: ReturnType<typeof Bun.serve>;

beforeAll(() => {
  server = Bun.serve({ port, fetch: () => new Response("ok") });
});

afterAll(async () => {
  await server.stop();
});
```

Reference: https://bun.com/docs/test/lifecycle, https://bun.com/docs/test/parallel

---

## 9. Isolation, parallel runs, concurrency and shards

| I need | Flag |
| --- | --- |
| Files across CPU cores, each in a fresh global | `--parallel[=N]` (implies `--isolate`) |
| A fresh global per file without parallelism (diagnosis) | `--isolate` |
| One global per worker, for many small files with no leak | `--parallel --no-isolate` |
| Fresh modules per file, one global, compiled code kept | `--isolate=modules` |
| Async tests of one file overlapping on I/O | `test.concurrent`, `--concurrent`, `concurrentTestGlob` |
| A slice of the suite per CI machine | `--shard=i/n`, balanced with `--timings` |

```bash
bun test --parallel                 # one worker per core
bun test --parallel=4               # four workers
bun test --parallel --no-isolate    # one global per worker
bun test --isolate                  # fresh global per file, one process
```

### What `--isolate` resets between files

1. a new `globalThis` (properties, patched built-ins and module state are gone);
2. empty ESM and CommonJS module registries;
3. servers, sockets, watchers, subprocesses and timers the file left open are closed, fake timers restored;
4. the `--preload` scripts run again in the new global.

Bun caches transpiled source and bytecode across globals; the cost is re-evaluating modules and preloads. Isolation closes leaked servers, so a forgotten server does not hang the run; without `--isolate` it does. `--isolate` does not repair a test that depended on a leak: it exposes it.

### Workers and the coordinator

Each worker gets `BUN_TEST_WORKER_ID` and `JEST_WORKER_ID` (also `VITEST_POOL_ID`, `VITEST_WORKER_ID`), a 1-based index. A shared database, port or directory derives from it (`BUN-TEST-10`):

```ts
const workerId = process.env.BUN_TEST_WORKER_ID ?? "1";
export const dbName = `app_test_${workerId}`;
export const port = 3100 + Number(workerId);
```

- Execution flags (`--timeout`, `--preload`, `--coverage`, `-t`, `--retry`, `--randomize`, …) are forwarded to workers.
- `--bail` has file granularity: once reached, no new file starts; running ones finish.
- Coverage, JUnit XML and snapshot writes are merged into one report.
- A crashed worker reports its file as failed and a new worker takes the rest.

### Concurrency inside a file

```ts
import { expect, test } from "bun:test";
import { baseUrl, resetDb } from "./test-server";

test.concurrent("GET /users", async () => {
  expect((await fetch(`${baseUrl}/users`)).status).toBe(200);
});

test.concurrent("GET /posts", async () => {
  expect((await fetch(`${baseUrl}/posts`)).status).toBe(200);
});

test.serial("resets the database", async () => {
  await resetDb();
});
```

```bash
bun test --concurrent               # every test concurrent, test.serial opts out
bun test --max-concurrency=8        # ceiling of simultaneous tests (default 20)
```

```toml
[test]
concurrentTestGlob = "**/*.integration.test.ts"
```

- Concurrency buys I/O wait time: ten tests waiting 200 ms each finish in about 200 ms. It buys no CPU; it is one thread.
- Concurrent tests share the global. Two tests writing the same module variable, table or `document` interfere by timing (`BUN-TEST-23`). `test.sequential` is an alias of `test.serial`.

### Order dependency: two problems with one name

| Symptom | Scope | Remedy |
| --- | --- | --- |
| tests of the same file interfere under concurrency | inside the file | `test.serial` |
| a file passes because another file ran first and left state | between files | move the setup into the file (`BUN-TEST-09`) |

`test.serial` sequences inside a file and changes nothing between files. `--parallel --no-isolate` does not restore your order either: it makes the failure intermittent.

```bash
bun test --randomize            # the suite has to pass in random order
bun test --seed 42              # reproduces the order that failed
bun test --isolate              # isolates the cause without parallelism
bun test --rerun-each 10        # repeats each file: flakiness unrelated to order
```

### Shards and timings

```bash
bun test --timings=.bun-test-timings.json --update-timings      # record durations
bun test --shard=2/4 --parallel --timings=.bun-test-timings.json
```

- `--shard=i/n` runs the i-th of n deterministic slices with no coordinator, 1-based. Without `--timings`, file `i` of the path-sorted list goes to shard `(i mod n) + 1`: balanced by count, not duration, and with no folder locality.
- `--timings=<file>` cuts slices by recorded time and keeps path neighbours together; files without an entry count as the median. Under `--shard`, `--update-timings` writes only that shard's files, so per-shard outputs combine without a merge.
- The timings file pays off when it persists between CI runs (cache or artifact).

Reference: https://bun.com/docs/test/parallel, https://bun.com/docs/guides/test/concurrent-test-glob

---

## 10. DOM and components

| I need | Setup |
| --- | --- |
| A DOM in every file | `[test] environment = "happy-dom"` (or `"jsdom"`), package installed as a dev dependency |
| A DOM in one file | `// @vitest-environment happy-dom` at the top of that file |
| The documented preload path | `GlobalRegistrator.register()` in its own preload (`BUN-TEST-07`, `BUN-TEST-25`) |
| `toBeInTheDocument`, `toHaveTextContent` | `expect.extend(matchers)` in a preload (`BUN-TEST-12`) |
| A clean `document` between tests | `cleanup()` in `afterEach` (`BUN-TEST-26`) |
| Types for `document` | `/// <reference lib="dom" />` at the top of the test file |
| Layout, size, scrolling | a real browser; happy-dom does not measure |

### 10.1 Setup with two preloads

```bash
bun add -d @happy-dom/global-registrator \
           @testing-library/react @testing-library/dom @testing-library/jest-dom \
           @testing-library/user-event
```

```ts
// test/happydom.ts — preload 1: browser globals
import { GlobalRegistrator } from "@happy-dom/global-registrator";

GlobalRegistrator.register();
```

```ts
// test/testing-library.ts — preload 2: matchers and cleanup
import { afterEach, expect } from "bun:test";
import { cleanup } from "@testing-library/react";
import * as matchers from "@testing-library/jest-dom/matchers";

expect.extend(matchers);

afterEach(() => {
  cleanup();
  document.body.innerHTML = "";
});
```

```toml
# bunfig.toml
[test]
preload = ["./test/happydom.ts", "./test/testing-library.ts"]
```

```ts
// test/matchers.d.ts — types only
import { TestingLibraryMatchers } from "@testing-library/jest-dom/matchers";
import { Matchers, AsymmetricMatchers } from "bun:test";

declare module "bun:test" {
  interface Matchers<T> extends TestingLibraryMatchers<typeof expect.stringContaining, void> {}
  interface AsymmetricMatchers extends TestingLibraryMatchers<any, any> {}
}
```

```tsx
/// <reference lib="dom" />
import { expect, test } from "bun:test";
import { render, screen } from "@testing-library/react";
import { CartSummary } from "./CartSummary";

test("shows the cart total", () => {
  render(<CartSummary items={[{ id: "1", cents: 1990 }]} />);
  expect(screen.getByRole("status")).toHaveTextContent("R$ 19,90");
});
```

- `import "@testing-library/jest-dom"` alone registers no matcher in `bun:test`; `expect.extend(matchers)` does (`BUN-TEST-12`).
- Two preload files, in this order: Testing Library inspects browser globals when evaluated. In a single preload a static `import` is evaluated before `register()` runs and `screen` queries throw; there the packages load with `await import()` after `register()` (`BUN-TEST-25`).
- The `void` in `TestingLibraryMatchers<…, void>` is intended. `bun:test` declares `toBeEmpty()` returning `void`; with `T` there, `tsc` fails inside `bun-types` with `TS2320` on `toBeEmpty`.
- `cleanup()` plus `document.body.innerHTML = ""` in the preload's `afterEach`: the `document` is shared by the file's tests, and without it `getByRole` finds the previous test's elements (`BUN-TEST-26`).
- Inference: with `[test] environment` the DOM exists before any preload runs, so the single-file ordering of `BUN-TEST-25` concerns the `GlobalRegistrator` path; supported by the DOM page stating that preload scripts run in the project's environment.

DOM code without React needs only a DOM:

```ts
/// <reference lib="dom" />
import { expect, test } from "bun:test";

test("registers the custom element", () => {
  class Counter extends HTMLElement {
    constructor() {
      super();
      this.innerHTML = "<p>0</p>";
    }
  }
  customElements.define("app-counter", Counter);

  document.body.innerHTML = "<app-counter></app-counter>";
  expect(document.querySelector("app-counter p")?.textContent).toBe("0");
});
```

### 10.2 Interaction: click, type, wait

| I need | Use | Avoid |
| --- | --- | --- |
| a user flow (click, type, tab) | `userEvent`, awaited | `fireEvent.click` for a flow |
| one specific event (`scroll`, `change` of a library input) | `fireEvent` | `userEvent` for one synthetic event |
| wait for an element to appear | `await screen.findBy*` | `waitFor` + `getBy*` |
| wait for a condition other than presence | `await waitFor(() => expect(…))` | `Bun.sleep` (`BUN-TEST-32`) |
| a state update outside an event | `act()` | wrapping `render`/`userEvent`, which already call `act` |

```tsx
/// <reference lib="dom" />
import { expect, test } from "bun:test";
import { render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { AddButton } from "./AddButton";

test("adds the item to the cart on click", async () => {
  const user = userEvent.setup(); // before render
  render(<AddButton productId="p-1" />);

  await user.click(screen.getByRole("button", { name: /add/i }));

  expect(await screen.findByRole("status")).toHaveTextContent("1 item");
  await waitFor(() => expect(screen.getByRole("button")).toBeDisabled());
});
```

`user.click` returns a promise; without `await` the assertion runs before the re-render.

### 10.3 Wait for the ready state, not the loading frame

A loading render often draws the same container as the ready screen. A wait on "the container exists", "the list is not empty" or "the element is not `null`" passes on the first render and the next assertion reads the skeleton; the CI diff shows `"title": undefined`, `"rows": []` (`BUN-TEST-30`).

```tsx
/// <reference lib="dom" />
import { expect, test } from "bun:test";
import { render, screen, waitFor, waitForElementToBeRemoved } from "@testing-library/react";
import { Preview } from "./Preview";

test("waits for the summary, not the frame", async () => {
  render(<Preview id="p-1" />);

  // Passes on the loading frame: the region exists from the first render.
  await waitFor(() => expect(screen.getByRole("region", { name: "Preview" })).toBeTruthy());

  // Waits for what only the ready state has.
  expect(await screen.findByRole("heading", { name: "Summary" })).toBeTruthy();
  // Or waits for the loading marker to go.
  await waitForElementToBeRemoved(() => screen.queryByRole("status", { name: /loading/i }));
});
```

### 10.4 A polling helper that fails loudly

A home-made loop that returns when its budget runs out moves the failure to the next assertion, with a message about the data instead of the wait. `waitFor` retries the assertion and throws the last failure at the deadline; a project helper keeps that contract (`BUN-TEST-31`).

```ts
// test/support/wait-until.ts — one helper per suite
import { act } from "@testing-library/react";

export async function waitUntil(check: () => void, { timeout = 2_000, interval = 10 } = {}) {
  const deadline = Date.now() + timeout;
  for (;;) {
    try {
      return check(); // an assertion, not a boolean
    } catch (error) {
      if (Date.now() >= deadline) throw error; // the last observed failure
    }
    await act(() => Bun.sleep(interval)); // the poll interval, not a guess at the duration
  }
}
```

Outside components, `expect.poll()` gives the same contract built in (§ 4.2).

### 10.5 What the component imports, compared with Vite

| In the component | Under `bun test` |
| --- | --- |
| `import logo from "./logo.svg"` | `file` loader: the absolute path on disk, not Vite's URL; assert on `alt` or presence, not the path |
| `import { ReactComponent as Logo } from "./logo.svg"` (SVGR) | does not work: it is a Vite plugin |
| `import "./Button.css"`, CSS Modules | not verified; probe it, or map `.css` to a harmless loader |
| `import text from "./terms.txt"` | `text` loader: a string |
| `import data from "./seed.json"` | parsed |
| `import { api } from "@/lib/api"` | resolved by `compilerOptions.paths`; `resolve.alias` from `vite.config.ts` is ignored |
| `import.meta.env.VITE_API_URL` | works when the variable is in the environment or a loaded `.env` |
| `import.meta.env.MODE` / `DEV` / `PROD` / `BASE_URL` | defined by `bun test`: `"test"`, `true`, `false`, `"/"` (§ 1) |
| JSX | native, when `compilerOptions.jsx` is not `"preserve"` |

```bash
echo 'import "./src/Button.css"; console.log("ok");' > /tmp/probe.ts && bun /tmp/probe.ts
```

```toml
# bunfig.toml — treat .css as text
loader = { ".css" = "text" }
```

A component that takes configuration by prop, tested without its container, touches neither `import.meta.env` nor assets.

### 10.6 Limits of happy-dom

```ts
// test/happydom.ts — after GlobalRegistrator.register()
import { jest } from "bun:test";

globalThis.ResizeObserver = class ResizeObserver {
  observe() {}
  unobserve() {}
  disconnect() {}
};

Object.defineProperty(window, "matchMedia", {
  writable: true,
  value: jest.fn().mockImplementation((query: string) => ({
    matches: false,
    media: query,
    onchange: null,
    addListener: jest.fn(),
    removeListener: jest.fn(),
    addEventListener: jest.fn(),
    removeEventListener: jest.fn(),
    dispatchEvent: jest.fn(),
  })),
});
```

- The official setup stubs `ResizeObserver` and `matchMedia`. `IntersectionObserver` is not mentioned: stub it and verify if a component uses it.
- Nothing measures: `getBoundingClientRect` returns zeros. A test about size, layout or scrolling belongs in a real browser (Storybook, Playwright).
- Under `--isolate` / `--parallel` every file gets its own window and the preload runs again; a DOM leak between files becomes impossible, and `cleanup()` still covers tests of the same file. With many small files, rebuilding the DOM per file can cost more than parallelism saves; measure, and consider `--parallel --no-isolate`.

Reference: https://bun.com/docs/test/dom, https://bun.com/docs/guides/test/testing-library, https://bun.com/docs/guides/test/happy-dom

---

## 11. Coverage, reporters and CI

| I need | Command or key |
| --- | --- |
| See which lines no test ran | `bun test --coverage` |
| A file for Codecov or an editor | `--coverage-reporter=lcov` → `coverage/lcov.info` |
| A gate that fails the build | `coverageThreshold` + `text` reporter (`BUN-TEST-27`, `BUN-TEST-28`) |
| JUnit XML for GitLab or Jenkins | `--reporter=junit --reporter-outfile=./junit.xml` (`BUN-TEST-29`) |
| Failures annotated on the PR in GitHub Actions | nothing; `bun test` detects Actions |
| One dot per test | `--dots` |

### 11.1 Coverage

Coverage answers which lines no test executed. It does not attest that executed lines were verified: an import and a call count as covered with zero `expect`. A threshold earns its place when measured from the real suite and set just below today's number.

```toml
[test]
coverage = true
coverageReporter = ["text", "lcov"]
coverageDir = "coverage"
coverageSkipTestFiles = true
coveragePathIgnorePatterns = ["**/*.gen.ts", "src/mocks/**"]
coverageThreshold = { lines = 0.85, functions = 0.85 }
```

- Excluded by default: `node_modules`, files loaded by non-JS/TS loaders (`.css`, `.txt`), and test files.
- The threshold is a fraction (`0.9`), not a percentage; `90` is unreachable. A scalar applies to lines and functions; a key left out of the table keeps the `0.9` default.
- The threshold is checked against each file in the report, not the `All files` average.
- `statements` is accepted and not enforced (`BUN-TEST-28`).
- Outside `--parallel`, the check runs with the `text` reporter enabled; a run with only `--coverage-reporter=lcov` exits `0` whatever the number (`BUN-TEST-27`). Under `--parallel` the coordinator merges coverage and checks the merged result.
- `coverageIgnoreSourcemaps = true` makes a TypeScript report point at transpiled lines.

### 11.2 Reporters

| Reporter | How | When |
| --- | --- | --- |
| default | — | local reading |
| dots | `--dots` or `--reporter=dots` | large suites |
| JUnit XML | `--reporter=junit --reporter-outfile=./junit.xml`, or `[test.reporter] junit = "junit.xml"` | CI that reads JUnit |
| GitHub Actions annotations | automatic | on Actions |

- Console output continues; the XML is written at the end, with `<properties>` for CI, commit and hostname. It holds no per-test stdout/stderr and no precise per-case timestamp.
- `--reporter-junit-suites=flat` (or `junitSuites = "flat"`) for tools that read only the test cases directly inside a file's suite.
- A custom reporter is possible through the WebKit Inspector Protocol domains `TestReporter` and `LifecycleReporter`; this doc does not cover them.

### 11.3 CI workflow: one job

```yaml
name: CI
on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: oven-sh/setup-bun@v2
        with:
          bun-version: 1.5.0          # pinned (BUN-TEST-15)
      - run: bun ci                   # frozen lockfile (BUN-PKG-02)
      - run: bun run typecheck        # bun test checks no types (BUN-TEST-18)
      - run: bun test --parallel --coverage
```

- Pinned version: runner flags and defaults change between minors (`BUN-TEST-15`).
- `bun ci`, not `bun install` (`BUN-PKG-02`, in [Bun](bun.md)).
- The type check is its own step (`BUN-TEST-18`).
- No `-u` (`BUN-TEST-05`) and no global `--retry` on any line.

### 11.4 Large suite: one shard per machine

```yaml
  test:
    runs-on: ubuntu-latest
    strategy:
      fail-fast: false
      matrix:
        shard: [1, 2, 3, 4]
    steps:
      - uses: actions/checkout@v4
      - uses: oven-sh/setup-bun@v2
        with: { bun-version: 1.5.0 }
      - run: bun ci
      - uses: actions/cache@v4
        with:
          path: .bun-test-timings.json
          key: bun-test-timings-${{ github.ref_name }}
      - run: bun test --shard=${{ matrix.shard }}/4 --timings=.bun-test-timings.json --parallel
```

`fail-fast: false` keeps every shard's result. Without a persisted timings file, the split falls back to file count. The test-runner page has a full workflow that records per-shard timings and saves them for the next run.

### 11.5 Fast PR job and JUnit

```yaml
      - run: bun test --changed=origin/${{ github.base_ref }} --parallel
```

```bash
bun test --parallel --coverage --reporter=junit --reporter-outfile=./junit.xml
```

`--changed` speeds up feedback; the whole suite still gates the merge. Under `--parallel` the coordinator produces one coverage report and one XML.

Reference: https://bun.com/docs/test/code-coverage, https://bun.com/docs/guides/test/coverage-threshold, https://bun.com/docs/test/reporters, https://bun.com/docs/test#ci%2Fcd-integration, https://bun.com/docs/test#large-codebases

---

## 12. Decision trees: symptom to fix

### 12.1 "Passes alone, fails in the suite"

```
Does the test pass alone and fail with the others?
├── Fails only when another file runs first
│   → state in the shared global. Detect: bun test --randomize
│     ├── An unrestored spy?            → mock.restore() in the preload — BUN-TEST-02
│     ├── A mock made in a preload?     → it applies to every file — BUN-TEST-03
│     └── Module or fixture state?      → move the setup into the file — BUN-TEST-09
│        (test.serial does not fix it: it sequences inside the file)
├── Fails only with --parallel
│   ├── Two tests fight over a database, port or directory → derive it from BUN_TEST_WORKER_ID — BUN-TEST-10
│   └── The preload starts something expensive → preload hooks wrap each file — BUN-TEST-24
├── Fails only when another test of the SAME file runs first
│   ├── test.concurrent or --concurrent in use? → shared state between concurrent tests — BUN-TEST-23
│   └── A component: leftovers in the DOM     → cleanup() in afterEach — BUN-TEST-26
├── Fails intermittently, with no order pattern
│   → bun test --rerun-each 20; suspect a missing await or a real timer
└── Passes on every laptop, fails on the slower CI runner
    ├── The diff shows the loading state (empty title, no rows) → the wait passed on the skeleton — BUN-TEST-30
    ├── The message is about the data, not the wait            → the polling helper gave up silently — BUN-TEST-31
    ├── A log or event is missing right after the call         → it lands later; wait for it — BUN-TEST-33
    └── A Bun.sleep(n) before the assertion                    → n was tuned on a laptop — BUN-TEST-32
```

### 12.2 "I need to replace a dependency"

```
Does the code under test receive the dependency (parameter, constructor, context)?
├── YES → pass a double. No mock, no global scope, no restoration (§ 6)
└── NO
    ├── A method of an object the test holds?
    │   → spyOn(obj, "method") + guaranteed mock.restore() — BUN-TEST-02
    └── An imported module?
        ├── Importing the original has a side effect (connection, listener, env)?
        │   → mock.module() in a preload, or a hoisted vi.mock / jest.mock — BUN-TEST-04
        └── No side effect?
            → mock.module() works; it is not removed by mock.restore() — BUN-TEST-03
              Three files mocking the same module: the dependency wanted to be a parameter.
```

### 12.3 "The component test does not work"

| Symptom | Fix |
| --- | --- |
| `document is not defined` | `[test] environment = "happy-dom"`, or the happy-dom preload (`BUN-TEST-07`) |
| `toBeInTheDocument is not a function` | `expect.extend(matchers)` in a preload (`BUN-TEST-12`) |
| `Cannot find name 'document'` (in `tsc` only) | `/// <reference lib="dom" />` at the top of the file |
| `screen` queries throw in a single preload | separate preloads, or `await import()` after `register()` (`BUN-TEST-25`) |
| `found multiple elements` | `cleanup()` in `afterEach` (`BUN-TEST-26`) |
| the assertion runs before the re-render | `await` the `userEvent`; prefer `findBy*` |
| SVG as a component, CSS Modules, `resolve.alias` break | the Vite boundary (§ 10.5); configuration by prop |
| depends on size, layout or scroll | a real browser test |

### 12.4 "I came from Jest or Vitest"

Test code usually runs as is. What does not migrate is configuration, because it lived in a file Bun does not read.

| Jest / Vitest | In `bun test` | Note |
| --- | --- | --- |
| `setupFiles`, `setupFilesAfterEnv`, `test.setupFiles` | `[test] preload` | under `--parallel` preload hooks wrap each file (`BUN-TEST-24`) |
| `globals: true` | `globals = "vitest"`, or nothing | globals exist by default and import from `bun:test` |
| `testEnvironment` / `environment: "jsdom"` or `"happy-dom"` | `[test] environment = "jsdom"` or `"happy-dom"` | package installed separately; `@jest-environment` / `@vitest-environment` comments work |
| `vi.mock("./mod", factory)` | same (hoisted), or `mock.module()` (not hoisted) | `BUN-TEST-04` |
| `vi.fn()`, `vi.spyOn()` | same, or `mock()`, `spyOn()` | |
| `restoreMocks`, `clearMocks`, `mockReset` | the same keys in `[test]` | none removes module mocks |
| `vi.useFakeTimers()` | same | the `Date` constructor is not swapped (`BUN-TEST-20`) |
| `testTimeout` | `--timeout <ms>` (default `5000`) | a flag, not a key |
| `bail` | `--bail` | file granularity under `--parallel` |
| `collectCoverage`, `coverage.*`, `coverageDirectory`, `coverageReporters` | `--coverage`, `coverage*` in `[test]` | fraction, and two silent conditions (`BUN-TEST-27`, `BUN-TEST-28`) |
| `testPathIgnorePatterns`, `test.exclude` | `pathIgnorePatterns` | |
| `rootDir`, `test.root` | `root` | |
| `verbose` | the default | `--only-failures` or `--dots` for less |
| `transform`, `extensionsToTreatAsEsm`, `haste`, `watchman` | do not exist | TS and JSX are native |
| `resolve.alias` from `vite.config.ts` | ignored | `compilerOptions.paths` |
| `define` from `vite.config.ts` | top-level `define` in `bunfig.toml` | |
| Vite plugins (SVGR, CSS Modules) | do not exist | § 10.5 |
| types for globals | `/// <reference types="bun-types/test-globals" />` in one file, or import from `bun:test` | after removing `vitest`: `bun-types/vitest` |

### 12.5 "Which CI command"

| Situation | Command |
| --- | --- |
| small suite | `bun test --parallel --coverage`, plus a type-check step (`BUN-TEST-18`) |
| large suite | a matrix of `--shard=i/n --parallel` with a cached `--timings` file |
| fast PR feedback | an extra job with `--changed=origin/<base>`; the full suite gates the merge |
| a CI that reads JUnit | `--reporter=junit --reporter-outfile=./junit.xml` (`BUN-TEST-29`) |
| a coverage gate | `text` among the reporters (`BUN-TEST-27`), `lines`/`functions` keys (`BUN-TEST-28`) |

Reference: https://bun.com/docs/guides/test/migrate-from-jest, https://bun.com/docs/test/parallel, https://bun.com/docs/test/mocks

---

## 13. Rules (`BUN-TEST-*`)

Citable by ID: a skill, a review or a PR comment references `BUN-TEST-27` without repeating the text. `MUST` and `NEVER` are normative; a violation is a bug, not style. A rule marked † is a decision of this doc, consistent with the official docs but not dictated by them; a review may argue a † rule, not the others without going to the source.

| ID | Rule |
| --- | --- |
| `BUN-TEST-01` | A test file **MUST** match one of the discovery patterns (`*.test.*`, `*_test.*`, `*.spec.*`, `*_spec.*`) — a file outside the pattern does not run and produces no warning. |
| `BUN-TEST-02` | `spyOn` **MUST** have guaranteed restoration (`mock.restore()` in `afterEach` or in the preload) — without it the spy leaks into the following tests. |
| `BUN-TEST-03` | `mock.module()` is **NEVER** undone by `mock.restore()`; a module mock **MUST** be registered in `--preload` or treated as global state of the test process. |
| `BUN-TEST-04` | A mock whose goal is to prevent an import side effect (connection, listener, env read at the top) **MUST** be registered in `--preload` — mocking after the import does not undo what already ran. |
| `BUN-TEST-05` | `--update-snapshots` (`-u`) **NEVER** appears in the CI test command, and the `__snapshots__/` directory **MUST** be versioned — a snapshot outside the repository is not an assertion. |
| `BUN-TEST-06` | A test whose assertion lives in a `catch`, callback or conditional branch **MUST** declare `expect.assertions(n)` or `expect.hasAssertions()`. |
| `BUN-TEST-07` | DOM registration (`GlobalRegistrator.register()`) **MUST** happen in `[test] preload`, **NEVER** inside a test file. |
| `BUN-TEST-08` | `test.only` **NEVER** is used as a way to disable the other tests — without `bun test --only` it filters nothing. |
| `BUN-TEST-09` | A test that depends on state left by **another file** **MUST** be fixed by moving the setup inside the file itself — `test.serial` **NEVER** solves this (it sequences inside the file) and no flag restores the shared global under `--isolate`; detection is `bun test --randomize`. |
| `BUN-TEST-10` | A test that uses a shared external resource (database, port, directory) **MUST** derive it from `BUN_TEST_WORKER_ID` when the suite runs with `--parallel`. |
| `BUN-TEST-11` | A test that documents a known bug **MUST** use `test.failing`, **NEVER** `test.skip` — `failing` warns when the bug is fixed. |
| `BUN-TEST-12` | A `@testing-library/jest-dom` matcher **MUST** be registered with `expect.extend` in a preload — the package `import` alone registers nothing in `bun:test`. |
| `BUN-TEST-13` | A positional filter that points at a **file** **MUST** start with `./` or `/` — without the prefix it is a filter by path substring, and glob is **NEVER** accepted. |
| `BUN-TEST-14` | `seed` in `bunfig.toml` **MUST** come with `randomize = true` — without it there is no effect, and the failure is silent. |
| `BUN-TEST-15` | A CI pipeline **MUST** pin the Bun version (`oven-sh/setup-bun` with a fixed `bun-version`, or a tagged image) — runner flags and defaults change between minors, and `latest` turns that into a failure with no commit. † |
| `BUN-TEST-16` | `retry` and `repeats` **NEVER** coexist in the same test — the source declares the combination invalid. |
| `BUN-TEST-17` | An asynchronous test **MUST** use `async`/`await`. The `done` parameter **NEVER** in new code — if declared and not called, the test hangs until the timeout and fails for the wrong reason. † |
| `BUN-TEST-18` | `expectTypeOf` **NEVER** counts as an executed verification — it is a no-op at runtime, and the CI **MUST** run `tsc --noEmit` in a separate step. |
| `BUN-TEST-19` | A snapshot of an object with a non-deterministic field (generated id, date, hash) **MUST** declare property matchers (`{ id: expect.any(String) }`) — without that the snapshot always fails and the team starts running `-u` by reflex. † |
| `BUN-TEST-20` | Freezing a date **MUST** use `setSystemTime` — `useFakeTimers` does not swap the `Date` constructor in `bun:test`, unlike Jest. |
| `BUN-TEST-21` | An assertion on a **formatted** date or time **MUST** pin the timezone explicitly (`TZ` on the command, or `process.env.TZ` in the test) — the runner's `Etc/UTC` only holds while `TZ` is not defined in the environment. † |
| `BUN-TEST-22` | `onTestFinished` **NEVER** in a concurrent test — the source declares it is not supported; use `test.serial`. |
| `BUN-TEST-23` | A test marked `concurrent` (or a suite under `--concurrent`) **NEVER** shares mutable state with another test of the same file — whatever depends on order or on shared state **MUST** be `test.serial`. † |
| `BUN-TEST-24` | Setup declared in `preload` **MUST** be idempotent and cheap, or parameterized by worker — under `--parallel`/`--isolate` the preload-level hooks wrap **each file**, not the execution. |
| `BUN-TEST-25` | `GlobalRegistrator.register()` and the `@testing-library/*` packages **MUST** live in separate preloads, in this order — in a single file, the packages **MUST** be loaded by `await import()` after the registration. |
| `BUN-TEST-26` | A file that renders a component **MUST** have `cleanup()` in `afterEach` (preferably in the preload) — the `document` is shared between the file's tests. |
| `BUN-TEST-27` | `coverageThreshold` **MUST** be accompanied by the `text` reporter enabled in every run outside `--parallel` — with only `--coverage-reporter=lcov` the process exits `0` even below the threshold. |
| `BUN-TEST-28` | `coverageThreshold` **NEVER** depends on the `statements` key — it is accepted and **not** enforced; the real gate is `lines` and `functions`. |
| `BUN-TEST-29` | `--reporter=junit` **MUST** be accompanied by `--reporter-outfile` — the source declares the pair mandatory. |
| `BUN-TEST-30` | A wait **MUST** target what only the ready state shows (a heading, a real row, the loading marker gone) — **NEVER** a condition the loading render already satisfies (the container exists, a list is not empty, an element is not `null`): the wait passes on the skeleton and the assertion reads it. † |
| `BUN-TEST-31` | A polling helper **MUST** fail at its deadline with the last observed failure, as `waitFor` does — a helper that returns silently moves the failure to the next assertion, with a message about the data instead of the wait. † |
| `BUN-TEST-32` | A wait for a render, an effect or a hook **NEVER** uses a fixed delay (`Bun.sleep(n)`, `await new Promise((r) => setTimeout(r, n))`) — wait on the condition. A delay that is the subject of the test (simulated latency, the order of two events) stays, with a comment saying why. † |
| `BUN-TEST-33` | An assertion on an effect that lands after the call returns (a log written by a post-response hook, an event emitted after the promise resolves) **MUST** wait for that effect first, and an absence assertion on such a collection **MUST** first prove the collection holds the entry it checks — otherwise it passes on an empty collection. † |

### 13.1 Where each rule applies

| Topic | Rules |
| --- | --- |
| § 2 Running | `01`, `08`, `13` |
| § 3 Configuration | `14` |
| § 4 Writing and assertions | `06`, `08`, `11`, `16`, `17`, `18`, `32`, `33` |
| § 5 Snapshots | `05`, `19` |
| § 6 Mocks | `02`, `03`, `04` |
| § 7 Time | `20`, `21` |
| § 8 Lifecycle and preload | `22`, `24` |
| § 9 Isolation and parallelism | `09`, `10`, `23` |
| § 10 DOM and components | `07`, `12`, `25`, `26`, `30`, `31` |
| § 11 Coverage and CI | `05`, `15`, `18`, `27`, `28`, `29` |

### 13.2 The minimum path

These nine travel with any test task, even when the section of their topic was not loaded. Entry criterion: the violation is silent; nothing errors in dev and the test stays green.

| ID | Why it is silent |
| --- | --- |
| `BUN-TEST-02` | the spy leaks and the defect shows up in another test |
| `BUN-TEST-03` | the module stays mocked with no warning |
| `BUN-TEST-05` | the snapshot records the regression instead of catching it |
| `BUN-TEST-06` | the test passes without executing an assertion |
| `BUN-TEST-09` | the suite passes in today's order and breaks in tomorrow's |
| `BUN-TEST-27` | the coverage gate exits `0` below the threshold |
| `BUN-TEST-28` | the declared threshold does not exist |
| `BUN-TEST-30` | the wait passes on the loading render: green on a fast machine, red on a slow runner |
| `BUN-TEST-33` | an absence assertion passes on a collection the effect has not reached yet |

---

## 14. Verification notes

### 14.1 Where the official docs contradict the Jest or Vitest habit

- One process, one global shared by every file, unless `--isolate` or `--parallel`.
- `mock.restore()` does not remove `mock.module()`; the three cleanups do different things.
- `useFakeTimers` does not swap the `Date` constructor; a fixed date is `setSystemTime`.
- A `beforeAll` that throws reports its tests as skipped, not failed.
- `repeats: N` runs N+1 times; `retry` with `repeats` is invalid.
- A test that declares `done` and does not call it hangs.
- `expectTypeOf` is a no-op at runtime.
- `onTestFinished` is not supported in a concurrent test.
- Preload-level hooks wrap each file under `--parallel`.
- `coverageThreshold` ignores `statements`, and outside `--parallel` it is checked only with the `text` reporter.
- `--reporter=junit` requires `--reporter-outfile`.
- A positional filter is a substring, not a glob; a file path starts with `./` or `/`.
- `-t` matches the name prefixed by its `describe` labels.
- `seed` in `bunfig.toml` does nothing without `randomize = true`.
- A timeout throws an uncatchable exception and kills the test's child processes.
- An unhandled error between tests exits `1` with every test green.

### 14.2 Where the official docs changed earlier readings of this topic

| Earlier reading | Official docs now | Effect here |
| --- | --- | --- |
| imports from `vitest` are rewritten to `bun:test` | `"vitest"` is a built-in module with Vitest semantics (`done` is the context, reverse `afterEach` order, `clearMocks` on, unhandled-error listeners) | § 1 boundary table |
| there is no DOM environment key; jsdom is not supported | `[test] environment`, `--environment`, `@vitest-environment` / `@jest-environment` comments; `happy-dom` and `jsdom` | § 10, § 12.4. `BUN-TEST-07` and `BUN-TEST-25` apply to the `GlobalRegistrator` path |
| `import.meta.env.MODE` / `DEV` / `PROD` / `BASE_URL` are `undefined` | defined in `bun test` (`"test"`, `true`, `false`, `"/"`) | § 1, § 10.5 |
| a module mock stays for the rest of the process | a module mock made in a test file is removed when the file ends; one made in a preload applies to every file. Confirmed on the local binary | § 6. `BUN-TEST-03`'s "treated as global state of the test process" is stricter than the documented file-level behavior (open item) |
| `mock.module` / `vi.mock` are not hoisted | top-level `vi.mock()` and `jest.mock()` are hoisted; `mock.module()`, `vi.doMock()`, `jest.doMock()` are not | § 6. A hoisted `vi.mock` also prevents the import side effect; `BUN-TEST-04` names only `--preload` (open item) |
| a leaked spy reaches the rest of the suite | at file end Bun restores active spies and clears calls; implementations stay; preload spies are not restored | § 6 |
| `jest.resetAllMocks()` / `vi.resetAllMocks()` behave alike | `vi`-made mocks follow Vitest: reset returns `vi.fn(impl)` to `impl` and a `vi.spyOn` spy to the original | § 6 |
| cleanup is a preload hook | `restoreMocks`, `clearMocks`, `mockReset`, `unstubEnvs`, `unstubGlobals` keys exist | § 3 |
| `useFakeTimers` leaves `Date` alone | the constructor identity is kept, but `Date`, `performance.now()` and `process.hrtime()` read the fake clock, which `jest.useFakeTimers()` starts at real time | § 7; `BUN-TEST-20` holds |
| `advanceTimersByTime(0)` fires zero-delay timers scheduled with 1 ms | a zero-delay fake timer is due at once; one set inside a fake timer callback is due 1 ms later | § 7 |
| `expect.addSnapshotSerializer()` is not implemented | implemented; `toMatchFileSnapshot()` also exists | § 5 |
| `expectTypeOf` is verified with `tsc --noEmit` | the warning names `bun check` / `bun test --check` | § 4.9. `BUN-TEST-18` names `tsc --noEmit` (open item) |
| `--shard` is a contiguous slice or round-robin | without `--timings`, file `i` goes to shard `(i mod n) + 1`; with `--timings`, slices by time keeping neighbours together | § 9 |
| `--only` is missing from the CLI flag list | `bun test --help` lists `--only`; the API reference still says `only` "skips all other tests" | § 2 |
| `onlyFailures` is not verified | `--only-failures` exists (CLI, Jest migration guide) | § 2 |
| the coverage threshold is one number for the suite | checked per file; a key left out keeps `0.9` | § 11 |

### 14.3 Observed on the local binary (Bun 1.5.0-canary.1), not stated by the official docs

- `test.only` without `--only` already ran only the marked test inside its file; other files still ran. With `--only`, files without `.only` ran no test.
- With `CI=true`, a file containing `test.only` failed with `.only is disabled in CI environments to prevent accidentally skipping tests`.
- Inference: `BUN-TEST-08`'s justification ("without `bun test --only` it filters nothing") does not describe this binary; the rule's outcome (do not commit `.only`) still holds. Confirm on the pinned release before relying on either behavior.

### 14.4 Two official pages that still diverge

- The DOM page imports `@testing-library/jest-dom` directly; the Testing Library guide uses `expect.extend(matchers)`. This doc follows the guide (`BUN-TEST-12`).

### 14.5 Not verified

- `import "./Button.css"` and CSS Modules at runtime under `bun test`.
- `IntersectionObserver` in happy-dom.
- Cost and idempotency of `GlobalRegistrator.register()` when the preload re-runs per file.
- What a snapshot matcher reports in CI when its snapshot file is missing (the docs say only that CI writes no new snapshots).
- The custom reporter protocol (`TestReporter`, `LifecycleReporter`) beyond its event names.

Reference: https://bun.com/docs/test/writing-tests#importing-from-vitest, https://bun.com/docs/test/dom, https://bun.com/docs/test/mocks, https://bun.com/docs/test/dates-times, https://bun.com/docs/test/snapshots, https://bun.com/docs/test/parallel, https://bun.com/docs/guides/test/coverage-threshold, https://bun.com/reference/bun/test/Test/only

---

## 15. Skill contract

How a Bun test skill consumes this doc.

### What to load

| Task | Sections |
| --- | --- |
| any test task | § 1, § 13.2 |
| write or edit a test file | § 4, plus § 5 for snapshots |
| replace a dependency or control time | § 6, § 7, § 12.2 |
| "passes alone, fails in the suite", flaky | § 12.1, § 8, § 9 |
| a React or DOM component | § 10, § 12.3 |
| CI, coverage, reporters | § 11, § 12.5 |
| configure a project from scratch | § 3, plus § 10.1 when there are components |
| migrate from Jest or Vitest | § 12.4 |
| a runtime API inside the test (`Bun.serve`, `bun:sqlite`) | [Bun](bun.md) |

A flag, `bunfig.toml` key or matcher absent from this doc was not verified here: check the official page and update the doc. Run `bun --version` before assuming a flag exists.

### How to cite

A finding cites the ID and this doc, and does not paraphrase the rule:

> `BUN-TEST-27` — `coverageThreshold` declared with `coverageReporter = ["lcov"]`. Outside `--parallel` the threshold is not checked and the job exits `0` below the number. See [Bun - Test](bun-test.md) § 11.

### Invariants a test skill enforces

1. An assertion that may not run carries a count (`BUN-TEST-06`).
2. Every `spyOn` has guaranteed restoration, in the preload or by `restoreMocks` (`BUN-TEST-02`).
3. A module mock is a decision about scope: file-level, or every file when made in a preload (`BUN-TEST-03`, `BUN-TEST-04`).
4. No fixed delay as a wait: `findBy*`, `waitFor`, `expect.poll` or fake timers (`BUN-TEST-32`).
5. Type checking is its own step (`BUN-TEST-18`).
6. A new skill records which sections of this doc it derives from, so an update propagates.

Reference: https://bun.com/docs/test
