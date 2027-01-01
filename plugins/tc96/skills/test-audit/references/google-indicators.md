# Google's indicators

The north star of a test audit: what Google publishes about its own tests, how to measure the same thing in another project and how to read the distance. They describe one company's code. Google presents the mix as a rough guideline and the coverage levels as general guidelines, with no ideal number for every product.

## Contents

1. Scorecard
2. Size and scope
3. The path to the mix
4. Measuring the flaky rate
5. Sources

## 1. Scorecard

| Indicator | Google | Measure here | Read it as |
| --- | --- | --- | --- |
| Mix, by scope | about 80% narrow (unit), 15% medium (integration), 5% end-to-end [1] | count of tests per level, from the runner; files when the runner does not say | the shape more than the number: § 2; what to do about it: § 3 |
| Size | as small as the rule allows [1] [2] | `signals.sh`, corrected by reading | a narrow test that is medium or large costs more than its rule |
| Flaky rate | about 0.15% of runs; near 1% the tests start to lose value [1] | § 4 | above 1%, fix this before adding tests |
| Coverage, whole project | 60% acceptable, 75% commendable, 90% exemplary [3] | the runner's coverage, per folder | only to find a risky folder nobody runs; never as proof |
| Coverage, changed lines | 90% a good floor, 99% reasonable [3] | the coverage report crossed with the diff of the last merged changes | the one coverage number worth a gate; `not measured` when those changes have no line that runs |
| Mutants that survive | no target; shown to the reviewer on changed lines [4] | the faults of step 7: injected and caught, the `guarded` ones left out | each survivor on a high risk is a finding |
| Tests in CI | what must not break has a test in CI, the "Beyoncé Rule" [1] [5] | high risks `proven` by a test that `blocks`, over all high risks; a hollow test does not count | the row to raise first |

Two rows are not Google's numbers: mutants and tests in CI have a practice and no published target. Their cell under "Google" in the report says `practice, no number`.

## 2. Size and scope

Google separates two things that "unit" and "e2e" mix up [1] [2]:

- **Size** is what the test needs to run. Small: one process, no network, no database. Medium: one machine, network to localhost only, a database allowed. Large: no such limit.
- **Scope** is how much code it proves: one unit, a few parts together, the whole system.

Inference: the levels of the Testing foundation fall on these scopes as follows, from their definitions. Unit, and one component mounted alone, are narrow. Integration and contract are medium. So is a page or a flow that runs its own components, hooks and cache with only the network replaced: several parts are proven together, whatever document it is mounted in. End-to-end is large. Say which criterion was used: counting every test in a simulated document as narrow can hide the whole middle.

| Shape | Seen as | Usual cause |
| --- | --- | --- |
| Pyramid | many narrow, some medium, few large | the reference |
| Ice cream cone | many large, few narrow | a prototype that grew, tests written only from the screen [1] |
| Hourglass | many narrow and large, few medium | parts too coupled to start alone [1] |

## 3. The path to the mix

The distance to 80/15/5 is not a finding, and the person still needs to know how to shorten it (`TEST-AUDIT-09`). Build the path from moves that are worth making on their own: each one closes a risk, cuts time, or replaces a test that proves little.

1. **Count** the tests by scope, with the criterion of § 2. Tests declared are enough; a table of cases counts once, and the examples of feature files count by the level their steps reach.
2. **Find the candidates** of each move, with a search that can be repeated, and read a sample of ten before using the number. It is an upper limit: say so.

   | Move | Candidates | Keep |
   | --- | --- | --- |
   | Lower: medium to narrow | tests that open a database or a route to check a validation, a refusal or a permission, and name no query | one test at the edge per rule, for the mapping |
   | Raise: narrow to medium | tests of a page or flow that replace three or more modules of the project itself | the same cases, with only the network, the clock and outside services replaced |
   | Add the middle | a composition root, a route table, a renewal flow that no test runs | a few cases per risk, not per line |
   | Merge | tests that go red for the same faults | the cheapest |
   | Large | journeys that exist and CI does not run; a journey of a high risk that no lower level proves | nothing added only to fill a share |
3. **Project** the mix after each move, in order of worth, with the counts and not only the shares.
4. **Name the target and why it stops there.** When every candidate has moved and the mix is still far, that is the limit of this design: rules that live in the database keep the middle large, and a product with few journeys does not need 5% of them. Propose the point where the next move no longer pays, and give the distance that is left.
5. **Keep it from drifting back**: one line for the project's testing doc saying where a new test of each kind goes (`TEST-01`), not a quota in CI.

A moved test is seen red at its new level before the old one is deleted.

## 4. Measuring the flaky rate

A flaky run is a test that passes and fails on the same code. In this order:

1. **CI history**: a job that failed and passed when run again on the same commit. Count the failures that went away over the runs of the period.
2. **Retries**: with `retries` on, the runner reports the tests that passed only on a retry. A suite with retries and no such report hides its rate: say so.
3. **Repeated runs** in the copy: the suite five to ten times, in random order when the runner has it. Here the same passing check runs again on purpose, so its record (`TEST-11`) is not reused.

Inference: with no failure in `n` test runs, the true rate is below about `3/n`, at 95% confidence (the rule of three, when runs are independent). Showing a rate below 0.15% takes about 2,000 test runs: 200 tests run ten times. With fewer, report "none seen in n runs", not zero.

A test that fails on every run is broken, not flaky, and a job cut at its time limit says nothing about its tests.

## 5. Sources

1. [Software Engineering at Google, chapter 11, Testing Overview](https://abseil.io/resources/swe-book/html/ch11.html): mix, size and scope, flaky rate, shapes, the Beyoncé Rule.
2. [Google Testing Blog, Test Sizes](https://testing.googleblog.com/2010/12/test-sizes.html): what each size may use.
3. [Google Testing Blog, Code Coverage Best Practices](https://testing.googleblog.com/2020/08/code-coverage-best-practices.html): the three levels, changed lines, why no number is mandated.
4. [State of Mutation Testing at Google](https://research.google/pubs/pub46584/): mutants on changed lines, shown in code review.
5. [Notes on the book](https://bagerbach.com/books/software-engineering-at-google/): the wording of the rule that names CI.

Where Google's own pages disagree on the flaky rate, both stand for their time: a [2016 study of its tests](https://testing.googleblog.com/2016/05/flaky-tests-at-google-and-how-we.html) gives about 1.5% of runs, and the book of 2020 about 0.15%.
