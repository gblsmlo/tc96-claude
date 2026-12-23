---
name: bug-hunter
description: 'Finds the cause of a bug in any layer (screen, request, server, use-case, database, build) and proves it, looks for unknown bugs in one feature, or fixes a bug behind a test that was red first. Reproduces before naming a cause, using the browser through browser-inspector when the bug is on a screen. Use before reading or changing code whenever someone reports that something is wrong, asks for bugs or asks to fix one, even when the bug looks simple: "the total on the orders page is wrong", "saving returns 500", "it worked last week", "this test fails and I do not know why", "find bugs in the checkout", "fix this bug". A question gets the cause and changes no file; only a request to fix changes code. Not for a symptom already placed in React code (react-review) or in queries and routes (tanstack-review), a slow React screen (react-perf-hunter), only looking at a page (browser-inspector), reviewing a diff (code-review) or writing a feature.'
version: 1.0.0
defines: [HUNT]
rules:
  - TEST@^1
  - BROWSE@^1
---

# bug-hunter

Turn "it is broken" into a cause that was proven, and into a fix when one was asked for.

| Asked to | Mode | Changes files | Steps |
| --- | --- | --- | --- |
| "why does X happen", a report, a stack trace, a red test | trace | no | 1 to 7 |
| "fix X" | fix | yes | 1 to 6, then 8 |
| "find bugs in X", "what is broken here" | hunt | no | 9 |

A report with no verb ("the total is wrong") is trace. In doubt, trace: then offer the fix in one line.

## References

| File | Holds | Read at |
| --- | --- | --- |
| [references/layers.md](references/layers.md) | how to find the first wrong place, by symptom; the skill that owns each layer | step 3 |
| [references/hunt.md](references/hunt.md) | what to try on a screen, a form, an endpoint, a write | step 9 |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| Not reproduced after three attempts that differ in means or data | Report `Not reproduced` with the attempts and the one fact that would help most; stop. No cause, no fix. |
| The behavior is what a spec or a test asks for | Say so with the line; stop. The person decides whether the spec is wrong. |
| Reproducing needs production, real data or a paid service | Ask first, naming what would be touched. |
| The fix changes a contract, a table or stored data | Give the cause and the options; wait for the person. |
| A second bug found on the way | One line under `Open`. |

## Steps

1. **State the symptom.** Expected, seen, where, since when, for whom. Take them from the report, the spec and the code. Ask one question only when nothing can be reproduced without the answer. Keep `git status --short`.
2. **Reproduce it** (`HUNT-01`), by the cheapest means that shows the same symptom:
   1. an existing test, run alone;
   2. a script or test in a temporary folder that calls the real module;
   3. a request to the local server;
   4. the screen: the skill `browser-inspector` with the URL, the exact path, what to watch and the root. It returns facts, never a cause.

   The app must be running for 3 and 4: reuse the server that answers, else start the project's dev command in the background, and stop it at the end. Write down the shortest command or path that fails, and how many times out of how many.
3. **Find the first wrong place.** Follow the value from where it is seen to where it is made, and check it at each crossing, as [layers.md](references/layers.md) says. The bug is between the last place it is right and the first place it is wrong. When it used to work: `git log -p -- <files>`.
4. **List up to three hypotheses**, each with the observation that would disprove it. Test the cheapest first, one at a time (`HUNT-04`). None survives: go back to step 3 with what was learned, once; then report what is known and stop.
5. **Read the owner's rules.** When the layer has a skill in [layers.md](references/layers.md), use it in its review or debug mode on the file, to name the rule ID and to catch a cause it knows and this skill does not.
6. **Prove the cause** (`HUNT-02`, `HUNT-03`). Remove only the cause and see the symptom go; restore it and see it return. trace changes no project file, so use one of:
   - the same call with the one input changed;
   - a copy of the module in a temporary folder with the one line changed;
   - the answer of the API faked in the browser (`browser-inspector`).

   In fix mode the red and green test of step 8 is this proof. No proof possible: send the cause to `claim-challenger` as a `finding`; it is reported as `probable` unless it holds.
7. **Report**, and check that `git status --short` equals step 1.
8. **Fix.**
   1. Write the test at the lowest level that shows the bug (`TEST-01`), in the project's runner: `bun-test`, `cucumber` or `playwright-bdd`. Run it: red, for the reported reason (`HUNT-06`).
   2. Change the cause, with the skill that owns the layer. No refactor, no second fix.
   3. Run the test: green. Run the tests of the folder (`TEST-08`), and the reproduction of step 2 again.
   4. Search for the same mistake elsewhere; list it under `Same pattern`, unfixed.
9. **Hunt.** One feature or flow; none named: ask which.
   1. Read its spec, its code and its tests, and list its inputs, states, refusals and writes.
   2. Pick from [hunt.md](references/hunt.md) the cases the tests leave out. Read the code for each, and keep those it does not handle.
   3. Run each one as in step 2, on local data. Seen failing: a bug, with steps 3 and 6. Not run, or not failing: `HUNT-07`.
   4. Stop at ten bugs, or when the list is done.

## Rules

- **`HUNT-01`** No cause is named before the symptom was reproduced. Why: a plausible cause for a symptom nobody saw sends the fix to the wrong place, and nothing shows it.
- **`HUNT-02`** A cause explains every symptom observed; the report names each one it does not explain. Why: the leftover symptom is often a second bug, or the sign of a wrong cause.
- **`HUNT-03`** A cause is proven when the symptom goes away without it and returns with it. Why: a symptom that only went away may have gone by chance.
- **`HUNT-04`** One change at a time, and a change that did not help is undone before the next. Why: two changes together prove neither.
- **`HUNT-05`** Temporary logs, files and records are gone at the end. In the browser, a logpoint is used instead of an edit. Why: a leftover log ships.
- **`HUNT-06`** A fix starts from a test that is red with the reported symptom, never with a setup or import error. Why: a test that never failed for the bug does not prove the fix.
- **`HUNT-07`** What was not seen failing is a suspicion, listed apart from the bugs. Why: the reader spends the same time on a false bug as on a real one.

## Severity

- **high**: data lost, changed or shown to the wrong person; a main flow that cannot be finished.
- **medium**: a wrong value or a false message on screen; a flow with a way around.
- **low**: a wrong look, a noise in the console, a rare case with no loss.

## Before the report

| Check | Passes when |
| --- | --- |
| the reproduction is a command or a path someone else can follow | yes |
| each cause has `file:line`, the quoted line, and its proof or the word `probable` | yes |
| trace, hunt: `git status --short` | the same as at step 1 |
| fix: the diff | only the cause and its test |
| servers, browsers and temporary folders of this run | gone |

## Report

```text
bug-hunter <trace|fix|hunt>: <symptom or feature>
Reproduced: <command or path> — <n of n> | Not reproduced: <attempts>; needs <fact>
Cause:      <file:line> — `<line>` — <how it makes the symptom> — <rule ID, or none> — <proven | probable>
Proof:      without it: <result>; with it: <result>
Not explained: <symptom, or none>
Ruled out:  <hypothesis> — <what disproved it>
Fix:        <file:line> — <change>; <test file>: red (<message>) → green; folder: <tests, passed, failed>   # fix
Bugs:       <severity> — <file:line> — <what breaks> — <reproduction>                                      # hunt
Suspicions: <file:line> — <what may break> — <what would prove it>                                         # hunt
Same pattern: <file:line, or none>
Open:       <second bug, question, what was not checked>
Running:    <nothing | what and why>
```
