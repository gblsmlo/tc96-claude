---
description: The scan order for a bun test review, and the symptom to cause table for flakiness.
---

# The scan order, and flakiness diagnosis

1. **Assertion that may not have run** — `BUN-TEST-06`. It comes first because it is the defect that produces a green test with no verification at all: `expect` in a `catch`, in a callback, inside an `if`. Look for `catch (` in test files and check whether there is a count.
2. **Mock and spy leakage** — `BUN-TEST-02`, `BUN-TEST-03`, `BUN-TEST-04`. Every `spyOn` without guaranteed restoration; every `mock.module` expecting to be undone; every mock trying to avoid an import side effect outside the preload.
3. **Isolation and order** — `BUN-TEST-09`, `BUN-TEST-10`, `BUN-TEST-23`, `BUN-TEST-24`. State across files, a shared resource under `--parallel`, concurrency with mutable state, an expensive preload.
4. **Waiting and time** — `BUN-TEST-30` to `BUN-TEST-33`, `BUN-TEST-20`, `BUN-TEST-21`. A missing `await` on `userEvent`; a fixed delay (`Bun.sleep`, a `setTimeout` promise); a wait on something the loading render already satisfies; a polling helper that returns silently at its deadline; a log or event asserted before the post-response hook wrote it; `useFakeTimers` used to freeze a date; a formatted date without a timezone. Read the suite's waiting helper **first**: one silent helper explains every finding behind it.
5. **Marks that erase signal** — `BUN-TEST-08`, `BUN-TEST-11`. A committed `.only`, a `.skip` covering a known bug.
6. **Snapshot** — `BUN-TEST-05`, `BUN-TEST-19`. `-u` in CI, `__snapshots__/` ignored, a non-deterministic field without a property matcher.
7. **DOM and component** — `BUN-TEST-07`, `BUN-TEST-12`, `BUN-TEST-25`, `BUN-TEST-26`. Registration outside the preload, matchers not registered, a single preload, missing `cleanup`.
8. **CI gates** — `BUN-TEST-15`, `BUN-TEST-18`, `BUN-TEST-27`, `BUN-TEST-28`, `BUN-TEST-29`. Unpinned version, missing typecheck, decorative threshold, `junit` without an outfile.
9. **Configuration** — `BUN-TEST-13`, `BUN-TEST-14`, `BUN-TEST-16`, `BUN-TEST-17`, `BUN-TEST-22`. A glob on the command line, `seed` without `randomize`, `retry` with `repeats`, `done`, `onTestFinished` in a concurrent test.

If a step produces a finding that invalidates the next one (the preload does not restore mocks; the suite does not pass with `--randomize`), **stop reviewing the interior** and report the change of shape, not the detail.

---

## Flakiness diagnosis: symptom → cause

The full tree is [Bun - Tests](../../../docs/bun/bun-tests.md) § 5.1. The reading of the probes:

| Symptom | Likely cause | Rule / satellite |
| --- | --- | --- |
| Passes alone, fails together, and `--isolate` fixes it | state in the shared global: spy, mocked module, module state | `BUN-TEST-02`, `BUN-TEST-03`, `BUN-TEST-09` |
| Fails only with `--parallel` | an external resource shared across workers | `BUN-TEST-10` |
| Fails only with `--parallel`, and it is setup that starts something | preload hooks wrap **each file** | `BUN-TEST-24` |
| Fails within the same file, depending on order | concurrency with mutable state | `BUN-TEST-23` |
| A component finds an element from another test | shared `document` without cleanup | `BUN-TEST-26` |
| Intermittent failure with no order pattern | a missing `await`, or a real timer | [Bun - Tests - DOM and Components](../../../docs/bun/bun-tests-dom-and-components.md) § 3 |
| Passes on every laptop, fails only on the (slower) CI runner, and the diff shows the loading state | a wait satisfied by the loading render | `BUN-TEST-30` |
| Same, and the message is about the data rather than the wait | a polling helper that gave up silently | `BUN-TEST-31` |
| Same, and a log or event is missing right after the call | the effect lands after the response; nothing waits for it | `BUN-TEST-33` |
| Same, and a `Bun.sleep(n)` precedes the assertion | `n` was tuned on a fast machine | `BUN-TEST-32` |
| Snapshot fails on every run | a non-deterministic field | `BUN-TEST-19` |
| A test "disappeared" from the report | `.skip`, or a file outside the pattern | `BUN-TEST-11`, `BUN-TEST-01` |
| All tests green and exit ≠ 0 | an unhandled error outside a test | [Bun - Tests - Execution and Configuration](../../../docs/bun/bun-tests-execution-and-configuration.md) § 6 |
| `beforeAll` failed and the report shows "skip" | a hook error skips the whole scope | [Bun - Tests - Lifecycle and Isolation](../../../docs/bun/bun-tests-lifecycle-and-isolation.md) § 2 |

**`test.serial` never resolves a dependency between files** — it sequences within the file. If the fix proposed by someone (or by you) is `test.serial` for a test that depends on another file, it is wrong: `BUN-TEST-09`.

---

---

## Related

- [Bun - Tests](../../../docs/bun/bun-tests.md) § 5.1 — the full flakiness tree
- `probes.md` — what to run first
- `severity-and-report.md` — classify and report
