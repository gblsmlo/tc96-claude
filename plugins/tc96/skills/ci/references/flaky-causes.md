---
description: Causes of a test that fails on CI and passes locally, with the log signal, the confirmation and the fix that keeps the assertion.
---

# Why a test fails on CI and passes locally

Classify each failure of the full run before fixing it. Each cause lists the signal in the log, how to confirm it, and
the fix that keeps the assertion intact (`CI-05`).

| Cause | Signal | Confirm | Fix |
| --- | --- | --- | --- |
| Clock in a fixture (`CI-06`) | passes some days, fails after a month turns; totals off by the items created "now" | read the fixture: a fixed period next to `new Date()` or a "win/close now" call | move every event the assertion counts into the fixed period (`closeAt(id, day(10))`) |
| Developer env file (`CI-04`) | `undefined` URL, a build step failing on a missing variable, only on the runner | `env -i` (or a clean shell) reproduces it; grep the test for `process.env` and spawned commands | commit `.env.test` with fixed public values; pass `env:` explicitly to a spawned build |
| Heavy setup in a timed hook (`CI-07`) | `beforeAll`/`beforeEach` timeout at 5 s on the first test of a file | time the setup alone; compare a 2-vCPU runner with the laptop | build the shared fixture at module load (top-level `await`) and clone it per test |
| Race of parallel requests (`CI-08`) | an intermediate state ("queued") sometimes missing; a side effect counted before the other request resolved | add a log of resolution order, or hold one promise | hold the later answer in a deferred promise until the earlier state is asserted; or wait for every outcome together |
| Order dependence | fails only with the whole file or package; passes with `-t` alone | run the test alone and in reverse order | give each test its own state; no module-level mutable data |
| Real network or clock | timeouts, DNS errors, `Date.now` drift | grep for `fetch(`, sockets, real timers | stub the boundary; fake timers only where the test is about time |
| Hidden by an earlier failure (`CI-03`) | a package never appears in the log | the runner stopped after the first failing workspace | rerun with `--no-exit-on-error` before declaring the suite green |

## How to prove a fix

- Rerun the fixed file or package three times in a row (races hide in one run).
- Then the affected packages once, with a timeout and the counts: time, files, tests, passed, failed, skipped.
- A full local run is the person's call; the full gate is CI's.
