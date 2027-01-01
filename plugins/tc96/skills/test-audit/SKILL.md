---
name: test-audit
description: 'Audits the test strategy of an existing project, read-only, from risk to decision: lists what cannot break, finds which test would catch each failure and whether CI runs it and blocks a merge on it, breaks the code in a copy to see whether that test goes red, scores the suite against Google''s indicators as its north star (test mix 80/15/5, test size, flaky rate, coverage of changed lines, surviving mutants), and returns an ordered backlog with a path to that mix. Use when someone asks whether the tests of a project can be trusted, where to start testing or what its coverage is worth: "audit our tests", "is 80% coverage enough", "which tests are missing", "the suite is slow and flaky, what do we cut", "audita a cobertura de testes", "por onde começo a testar este projeto". Not for writing or reviewing one test (bun-test, cucumber, playwright-bdd), why one test fails (bug-hunter), adopting the harness (project-audit) or judging a build (build-judge).'
version: 1.1.0
defines: [TEST-AUDIT]
rules:
  - TEST@^1
---

# test-audit

Say which failures the tests of a project would catch, which they would not, and what to do first. It starts at the risks, not at the coverage report: coverage says which lines ran, not what was proven.

Google's indicators are the north star: they show the direction and the distance. The risks decide the order (`TEST-AUDIT-02`).

## References

| File | Holds | Read at |
| --- | --- | --- |
| [scripts/signals.sh](scripts/signals.sh) | files fixed most, fixes with no test, test files by guessed size, skipped and silent tests, what CI runs | steps 2 and 5 |
| [references/ci-gate.md](references/ci-gate.md) | whether CI starts, ends and blocks a merge, and the values of "In CI" | step 4 |
| [references/google-indicators.md](references/google-indicators.md) | each indicator: Google's reference, how to measure it, how to read it, its source; the path to the mix | steps 5 and 10 |
| [Testing](../../docs/foundations/testing.md) §§ 1 to 3 | the levels and the `TEST-*` rules; the project's own `docs/foundations/testing.md` wins | step 1 |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| No test at all | Steps 1 to 3, then 8: the backlog is the first test of each high risk. The scorecard is `not measured`. |
| Running a suite needs production, real accounts, a paid service or secrets | Ask first, naming what would be touched. No answer: `not measured`. |
| The person asks to fix a finding | Finish the report; then the skill that owns the level writes the test (`bun-test`, `cucumber`, `playwright-bdd`). |
| A fault injected shows that the code is already wrong | One line under `Open`; the cause belongs to `bug-hunter`. |
| One folder or feature is named | Same steps, on that scope only. |

## Steps

### Start: what cannot break

1. **Set the scope.** The project root, or the part named. Keep `git status --short` for step 11. Make the copy of step 7 now when the clone is shallow, and fetch its history there. Read the project's testing doc.
2. **Read the history.** `bash "${CLAUDE_SKILL_DIR}/scripts/signals.sh" --target <root> --section history`. It counts fixes by the subject of the commit: open the diff of the fixes of the first files, for what broke and because a subject can be wrong. The sections `tests` and `ci` are for step 5 (`TEST-AUDIT-01`).
3. **List 10 to 20 risks**, fewer in a small project. Each is a failure someone would notice ("a member reads another company's invoice"), not a file or a module.
   - Impact, from the code and the specs: sign-in, permissions, money, data lost or shown to the wrong person, a main flow that cannot be finished, outside services.
   - Likelihood, from the history: files fixed often. Fixes are likelihood, not impact: a translation file changes every week and breaks little.
   - Rank each high, medium or low, and give the reason in a few words. Impact on the business is not in the code, so each rank the person did not confirm is `assumed` in the report. Go on without waiting for the answer.

### Middle: what the tests prove, and at what cost

4. **See whether CI runs and blocks**, with the five questions of [ci-gate.md](references/ci-gate.md). When nothing blocks a merge, that is the first line of the answer and of the backlog, whatever the tests are worth.
5. **Fill the scorecard**, with `signals.sh --section tests` and `--section ci`, one row per indicator of [google-indicators.md](references/google-indicators.md), from CI's own history first and then from a run in the copy of step 7. Correct the sizes that `signals.sh` guessed by reading the files it lists. List the large source files that the coverage report does not name at all: no test loads them, and the total does not show it.
6. **Match each risk to a test.** Open the test and name the assertion that would go red; a title or a covered line is not a match. Write its level, its size and its value of "In CI". No assertion, but a test that runs the line: step 7 settles it. Match the rule and the place that applies it apart: a guard with ten tests protects nothing on a route that stopped calling it.
7. **Break the code** for every high risk that has a test, in a copy (`TEST-AUDIT-06`):

   ```sh
   copy="$(mktemp -d)/copy" && git clone -q --no-hardlinks <root> "$copy"
   ```

   Install or link the dependencies there. A change not committed yet is not in the copy: say so, or apply its diff. Run the test green first. Then make one small fault that is the risk itself, run the test, and undo it. Two or three per high risk are enough; a medium or low risk gets one, only when it is cheap. Take them from:
   - the rule: drop the permission check, swap `<` for `<=`, return before the write;
   - the place that applies it: the route, handler or composition root no longer calls the guard, or ignores its answer;
   - a recent fix, undone: `signals.sh --section tests` lists those that came with no test.

   | Result | Is |
   | --- | --- |
   | red by an assertion, with at least one test run | `proven`; a wrong path or an import error is red too, and proves nothing |
   | green, and still green in the whole suite that can reach it: the package, its dependents, the component tests, the feature files | `hollow` (`TEST-AUDIT-08`) |
   | green because another protection stops the harm | `guarded`: name the second one, and leave the fault out of the count |

   Count the faults of the high risks apart.

### End: what to do

8. **Decide each finding**, by the table below.
9. **Order the backlog**: what makes CI block first, then the high risks, then what makes the team ignore a red suite, then cost. Keep ten items at most; each says the risk it closes, the level, and the command that will show it done. Try the first items in the copy when they are small: the new test passes on the code as it is and goes red with the fault.
10. **Draw the path to the mix**, as [google-indicators.md](references/google-indicators.md) § 3 says: the mix now, the moves with their number of tests, the mix after each one, the target and why it stops there (`TEST-AUDIT-09`).
11. **Close.** Delete the copy. `git status --short` equals step 1's.

| Finding | Decision |
| --- | --- |
| A high risk with no test, or a hollow one | **Create** it at the lowest level that proves it (`TEST-01`) |
| A flaky test on a high risk | **Fix** it before adding others: it teaches people to ignore red (`TEST-06`) |
| A good test that CI does not run, or whose step cannot fail | **Connect** it to the gate (`TEST-09`) |
| A tool the runner lacks, so its tests are skipped with no one told | **Connect** them: install it, or fail in CI when it is missing |
| The code is proven and the operation does not run (a backup never scheduled, an alert with no receiver) | **Operate** it: an owner and a date, not a test |
| A large test for a rule that lives in one unit | **Lower** it: write the small one, see it catch the fault, then drop the large one |
| A test that catches no fault, or repeats a cheaper one | **Remove** it (`TEST-03`) |
| A low risk with no test | **Accept** it, in one line |

In old code that is hard to test, the first item is a test that fixes the present behavior, not a refactor.

## Rules

- **`TEST-AUDIT-01`** The list of risks is written before any test or coverage report is opened. Why: who reads the tests first lists the risks the tests already cover.
- **`TEST-AUDIT-02`** An indicator orients, it never decides. Each finding names the risk it leaves open; a distance to Google's number alone is not a finding, and no total is proposed as a gate. Why: Google calls its mix a rough guideline and leaves the coverage target to each team, and a number that is a target gets met without proving anything.
- **`TEST-AUDIT-03`** A risk is `proven` only when its test was seen red with the fault in place. Read but not run is `mapped`. Why: a test that runs the line and asserts nothing looks the same in every report.
- **`TEST-AUDIT-04`** Only a test that CI runs to the end, and whose failure stops a merge, counts as protection; each risk has its value of "In CI". Why: a required check in a rule that is switched off looks the same in the workflow file.
- **`TEST-AUDIT-05`** What was not measured is written `not measured`, with why; it is never estimated, and a pass over few runs is reported with its number of runs. Why: an invented number is quoted long after the audit.
- **`TEST-AUDIT-06`** Faults, repeated runs and coverage happen in a copy outside the repository. Why: a fault left behind ships.
- **`TEST-AUDIT-07`** Every high risk ends `proven` by a test of the CI gate, in the backlog, or accepted by a person who is named. The skill never accepts a high risk by itself. Why: this, and not a percentage, is when an audit is done.

- **`TEST-AUDIT-08`** A fault is called `hollow` only after every suite that can reach the line ran with it in place. Why: the first test tried is often not the one that guards the line, and a false finding costs the trust in the true ones.

- **`TEST-AUDIT-09`** The report has the path to the mix, also when the distance is small or the target proposed is not 80/15/5. Each move has a number of tests, a reason of its own and the mix after it. Why: a distance with no path leaves the reader to guess, and the easy guess is to write end-to-end tests to fill a share.

## Report

In the person's language, the labels included.

```text
Test audit: <scope> at <commit>
Answer: <in two sentences: what would be caught, what would not, what to do first>

Risks
| Risk | Rank (<confirmed|assumed>) | Test | Level, size | In CI | State |
<In CI: blocks | runs | does not finish | no>
<state: proven | guarded | mapped | hollow (a test runs the line and stays green) | flaky | none>

North star (Google)
| Indicator | Here | Google | Reading |
<Here: the number and how it was measured, or "not measured: why">

Path to the mix (80/15/5)
| Move | Tests | Why it pays | Narrow / medium / large after it |
<first row: now; last line: the target, why it stops there, and the distance left>

Backlog
1. <create|fix|connect|operate|lower|remove> — <what> — closes <risk> — done when <command and result>

Accepted: <low risks> | High risks waiting for a person: <risk, or none>

Faults: <n with a real effect, n caught; on high risks: n, n> | left out: <n guarded>
| Fault | Result |
<red by which assertion | green>

Open
- <question, code already wrong, what was not checked>

Read-only: <same | changed: files>
```
