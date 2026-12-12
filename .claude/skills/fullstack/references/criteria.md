# Criteria

A sprint passes only when **every contract check passes** and **every criterion scores at or above its minimum** in the run's `thresholds`. One miss fails the sprint; nothing is averaged. Scores are integers from 0 to 10.

The criteria ask "does it follow our principles?", never "is it nice?". Words like "beautiful", "premium", "delightful" or "museum quality" are kept out of this file on purpose: they cannot be checked, and they pull every product toward the same look.

| ID | Question | Default minimum |
| --- | --- | --- |
| `functionality` | Does each story work beyond the happy path: invalid input refused with a reason, empty states, reload, back, double submit, data still right after a change elsewhere? | 7 |
| `fidelity` | Does the feature do what the spec's feature and its "done when" mean, completely, or is it a stub that satisfies the letter? | 7 |
| `ux` | Does it follow the spec's product principles and these rules: the result of every action is visible without a reload; each state (loading, empty, error, done) has its own screen; every control is reachable and usable by keyboard with a visible focus; nothing breaks or overflows at 375 px; words are consistent with the rest of the product? | 6 |
| `robustness` | Are the server log and the browser console free of errors and failed requests during the whole test, and does a failed request show a message instead of a broken screen? | 8 |
| `architecture` | Do the typecheck, the tests and the boundary check pass, and did the feature land on its capability's vertical, reached only through each feature's door, with no payload type written in a client? | 7 |

The contract checks are not scored: `checks_passed` must equal `checks_total`, the earlier sprints' checks included.

## Anchors

| Score | Means |
| --- | --- |
| 10 | Nothing found after deliberate attempts to break it |
| 8 – 9 | Only `minor` findings, none that a person would hit in normal use |
| 6 – 7 | One `major` finding, or several `minor` ones a person would hit |
| 3 – 5 | Two or more `major` findings, or one that blocks a story with a workaround |
| 0 – 2 | A `blocker`: a story cannot be completed, data is lost or wrong, or the app does not start |

Severity: a `blocker` stops a story or loses or corrupts data; a `major` makes a story wrong or confusing in normal use; a `minor` is visible but does not change what the person achieves.

## Calibration

These examples show how the scale is applied. The run's `calibration.md` adds the person's own cases, and those win where they differ.

**1. The bug that was talked away.** The edit form saves, but after reload the old value is back for one record in five (a race between two requests). The evaluator wrote: "intermittent, likely a test artifact, `functionality` 8". **Right score: `functionality` 3, `blocker`.** Lost data is a blocker whether it happens every time or one time in five; "likely a test artifact" needed a rerun that proved it, and there was none.

**2. The surface test.** The list renders the seeded records and the evaluator gave `fidelity` 9. Nobody created a record, filtered, or opened an empty account. **Right score: none yet.** A score with no check behind it is not a score: the evaluation is incomplete and goes back.

**3. The stub that passes the letter.** "Done when: a member can see the group's monthly total." The screen shows a number, but it ignores the month selector and sums everything. Every contract check passed because none changed the month. **Right score: `fidelity` 4, `major`.** The contract missed a case; the score follows the spec's meaning, and the finding names the missing check for the next contract.

**4. The cosmetic finding scored as a failure.** The empty state's illustration is 4 px off center at 375 px. The evaluator gave `ux` 5. **Right score: `ux` 9, `minor`.** It is visible, changes nothing a person achieves, and is the only finding.

**5. The error behind a working screen.** Every check passed, but each page load logs `500 GET /api/notifications` and the badge silently shows 0. **Right score: `robustness` 4, `major`.** A screen that looks fine while its data request fails is wrong data shown as right.

## Changing the criteria

A criterion or a minimum changes in this file, for every run, only after the traces of several runs show the same disagreement with the person. One run's tuning goes into that run's `thresholds` and `calibration.md`. When the wording of a criterion changes, read the next run's evaluations for what the new words pulled toward.
