# Criteria

A sprint passes only when **every check passes** and **every criterion scores at or above its minimum** in the run's `thresholds`. One miss fails the sprint; nothing is averaged. Scores are integers from 0 to 10. The earlier sprints' checks are included: `checks_passed` must equal `checks_total`.

The criteria ask "does it follow the contract and the repository's rules?", never "is it nice?". Words like "beautiful" or "premium" are kept out of this file on purpose: they cannot be checked.

| ID | Question | Default minimum |
| --- | --- | --- |
| `functionality` | Does each row work beyond the happy path: invalid input refused with a reason, empty states, reload, back, double submit, a second user, data still right after a change elsewhere? | 7 |
| `fidelity` | Does the delivery do what each row's "Done when" and its meaning say, completely, or is it a stub that satisfies the letter? | 7 |
| `ux` | Does it follow the contract's `## Principles` and the rules below? Exists only when a person-facing flow changes | 6 |
| `robustness` | Are the server log and the browser console free of errors and failed requests during the whole test, and does a failed request show a message instead of a broken screen? | 8 |
| `architecture` | Do the type check, the tests and the repository's boundary check pass, did the feature land where the repository's `AGENTS.md` and architecture document place it, and does no builder commit change a tester's test? | 7 |

When the flow changes no screen, the orchestrator deletes the `ux` line from the run's `thresholds`, and the tester leaves it out of the `scores` block.

### The rules of `ux`

Each is checked in the changed flow. A finding cites the rule and the step of the flow where a person meets it.

| ID | Rule |
| --- | --- |
| `UX-01` | Every screen that loads, submits or lists shows a loading, an empty, an error and a success state. |
| `UX-02` | Every submit, save, delete or toggle gives visible feedback: a pending state on the control, then the result. |
| `UX-03` | A refusal says what happened and what to do, in the app's language, next to where it happened. |
| `UX-04` | Deleting, revoking or overwriting asks for confirmation or offers an undo, and names what will be lost. |
| `UX-05` | Every control is reachable by keyboard in a logical order with a visible focus, and a dialog traps and returns focus. |
| `UX-06` | Inputs have labels, icon buttons have an accessible name, and images that carry meaning have alt text. |
| `UX-07` | A person can cancel, go back or leave a step without losing what they typed, unless the contract says otherwise. |
| `UX-08` | The flow uses the UI kit's components and the patterns of the screens around it. |
| `UX-09` | Labels and messages use the terms of the issue and the contract, not code names. |
| `UX-10` | The steps a person walks are the steps the contract describes: no missing, extra or reordered step. |

Also: nothing breaks or overflows at 375 px. Why: these are the rules a person-facing flow most often breaks, and each can be seen from outside.

## Anchors

| Score | Means |
| --- | --- |
| 10 | Nothing found after deliberate attempts to break it |
| 8 – 9 | Only `minor` findings, none that a person would hit in normal use |
| 6 – 7 | One `major` finding, or several `minor` ones a person would hit |
| 3 – 5 | Two or more `major` findings, or one that blocks a row with a workaround |
| 0 – 2 | A `blocker`: a row cannot be completed, data is lost or wrong (a build that does not start also fails every check of the sprint) |

Severity: a `blocker` stops a row or loses or corrupts data; a `major` makes a row wrong or confusing in normal use; a `minor` is visible but does not change what the person achieves.

## Calibration

These examples show how the scale is applied. `<repo>/.specs/calibration.md` adds the person's own cases, and those win where they differ.

**1. The bug that was talked away.** The save route answers 200, but after a reload the old value is back for one record in five (a race between two requests). The tester wrote: "intermittent, likely a test artifact, `functionality` 8". **Right score: `functionality` 3, `blocker`.** Lost data is a blocker whether it happens every time or one time in five; "likely a test artifact" needed a rerun that proved it, and there was none.

**2. The surface test.** The list renders the seeded records and the tester gave `fidelity` 9. Nobody created a record, filtered, or opened an empty account. **Right score: none yet.** A score with no check behind it is not a score: the evaluation is incomplete and goes back.

**3. The stub that passes the letter.** "Done when: a member can see the group's monthly total." The screen shows a number, but it ignores the month and sums everything. Every check passed because none changed the month. **Right score: `fidelity` 4, `major`.** The checks missed a case; the score follows the row's meaning, and the finding names the missing check for the next round.

**4. The cosmetic finding scored as a failure.** The empty state's illustration is 4 px off center at 375 px. The tester gave `ux` 5. **Right score: `ux` 9, `minor`.** It is visible, changes nothing a person achieves, and is the only finding.

**5. The error behind a working screen.** Every check passed, but each page load logs `500 GET /api/notifications` and the badge silently shows 0. **Right score: `robustness` 4, `major`.** A screen that looks fine while its data request fails is wrong data shown as right.

## Changing the criteria

A criterion or a minimum changes in this file, for every run, only after the traces of several runs show the same disagreement with the person. One run's tuning goes into that run's `thresholds` and `<repo>/.specs/calibration.md`. When the wording of a criterion changes, read the next run's evaluations for what the new words pulled toward.
