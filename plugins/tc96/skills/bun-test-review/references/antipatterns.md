---
description: The antipattern grid of the bun test rules, with IDs and the note that owns each.
---

# Most frequent antipatterns, with IDs

Quick scan grid. Check the body of the rule through `id-map.md`: the whole family is declared in § 13 of [Bun Test](../../../docs/bun/bun-test.md).

| Antipattern | ID | Section |
| --- | --- | --- |
| `expect` in a `catch` without an assertion count | `BUN-TEST-06` | [Bun Test](../../../docs/bun/bun-test.md) § 4 |
| `spyOn` without guaranteed `mock.restore` | `BUN-TEST-02` | [Bun Test](../../../docs/bun/bun-test.md) § 6 |
| Expecting `mock.restore` to undo `mock.module` | `BUN-TEST-03` | [Bun Test](../../../docs/bun/bun-test.md) § 6 |
| `mock.module` in the test body to avoid the real module's connection | `BUN-TEST-04` | [Bun Test](../../../docs/bun/bun-test.md) § 6 |
| `test.serial` for a dependency between **files** | `BUN-TEST-09` | [Bun Test](../../../docs/bun/bun-test.md) § 9 |
| Database, port or directory shared under `--parallel` | `BUN-TEST-10` | [Bun Test](../../../docs/bun/bun-test.md) § 9 |
| Expensive `beforeAll` in the preload with `--parallel` on | `BUN-TEST-24` | [Bun Test](../../../docs/bun/bun-test.md) § 8 |
| `onTestFinished` in a concurrent test | `BUN-TEST-22` | [Bun Test](../../../docs/bun/bun-test.md) § 8 |
| Concurrent test sharing mutable state | `BUN-TEST-23` | [Bun Test](../../../docs/bun/bun-test.md) § 9 |
| `test.skip` for a known bug | `BUN-TEST-11` | [Bun Test](../../../docs/bun/bun-test.md) § 4 |
| `.only` committed "to disable the rest" | `BUN-TEST-08` | [Bun Test](../../../docs/bun/bun-test.md) § 2 |
| `-u` in the CI command, or `__snapshots__/` git-ignored | `BUN-TEST-05` | [Bun Test](../../../docs/bun/bun-test.md) § 5 |
| Snapshot of an object with a random `id` or a `Date` | `BUN-TEST-19` | [Bun Test](../../../docs/bun/bun-test.md) § 5 |
| `expectTypeOf` treated as an executed check | `BUN-TEST-18` | [Bun Test](../../../docs/bun/bun-test.md) § 4 |
| `retry` and `repeats` on the same test | `BUN-TEST-16` | [Bun Test](../../../docs/bun/bun-test.md) § 4 |
| Test with a `done` parameter | `BUN-TEST-17` | [Bun Test](../../../docs/bun/bun-test.md) § 4 |
| `useFakeTimers` to pin `new Date` | `BUN-TEST-20` | [Bun Test](../../../docs/bun/bun-test.md) § 7 |
| Assertion on a formatted date without a fixed timezone | `BUN-TEST-21` | [Bun Test](../../../docs/bun/bun-test.md) § 7 |
| `import "@testing-library/jest-dom"` expecting the matchers | `BUN-TEST-12` | [Bun Test](../../../docs/bun/bun-test.md) § 10 |
| `GlobalRegistrator.register` inside the test file | `BUN-TEST-07` | [Bun Test](../../../docs/bun/bun-test.md) § 10 |
| Happy-dom and Testing Library in a single preload, with a static import | `BUN-TEST-25` | [Bun Test](../../../docs/bun/bun-test.md) § 10 |
| `render` without `cleanup` in `afterEach` | `BUN-TEST-26` | [Bun Test](../../../docs/bun/bun-test.md) § 10 |
| `user.click(...)` without `await` | § 10.2 | [Bun Test](../../../docs/bun/bun-test.md) § 10.2 |
| `coverageThreshold` with only the `lcov` reporter, outside `--parallel` | `BUN-TEST-27` | [Bun Test](../../../docs/bun/bun-test.md) § 11 |
| Coverage threshold declared on `statements` | `BUN-TEST-28` | [Bun Test](../../../docs/bun/bun-test.md) § 11 |
| `--reporter=junit` without `--reporter-outfile` | `BUN-TEST-29` | [Bun Test](../../../docs/bun/bun-test.md) § 11 |
| File named `*.tests.ts` or `teste*.ts` | `BUN-TEST-01` | [Bun Test](../../../docs/bun/bun-test.md) § 2 |
| Glob in the positional argument, or a path without `./` | `BUN-TEST-13` | [Bun Test](../../../docs/bun/bun-test.md) § 2 |
| `seed` without `randomize = true` | `BUN-TEST-14` | [Bun Test](../../../docs/bun/bun-test.md) § 3 |
| `bun@latest` in CI | `BUN-TEST-15` | [Bun Test](../../../docs/bun/bun-test.md) § 11 |
| `--changed` as a merge gate | § 2 | [Bun Test](../../../docs/bun/bun-test.md) § 2 |
| Global `--retry` in the CI command | § 4.3 | [Bun Test](../../../docs/bun/bun-test.md) § 4.3 |
| A fixed delay (`Bun.sleep`, a `setTimeout` promise) waiting on a render, an effect or a hook | `BUN-TEST-32` | [Bun Test](../../../docs/bun/bun-test.md) § 4 |
| A wait on "the container exists" or "the list is not empty", which the loading render already satisfies | `BUN-TEST-30` | [Bun Test](../../../docs/bun/bun-test.md) § 10 |
| A polling helper that returns silently when its budget runs out | `BUN-TEST-31` | [Bun Test](../../../docs/bun/bun-test.md) § 10 |
| A log or event asserted right after the call, when a post-response hook writes it | `BUN-TEST-33` | [Bun Test](../../../docs/bun/bun-test.md) § 4 |
| `not.toContain` on a collection the effect may not have reached yet | `BUN-TEST-33` | [Bun Test](../../../docs/bun/bun-test.md) § 4 |

