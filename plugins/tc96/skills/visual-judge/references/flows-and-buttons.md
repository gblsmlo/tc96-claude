---
description: What to look for in a process split in steps (a wizard) and in a pair of confirm and cancel buttons, which signs are faults, which are only questions, and the dated source of each.
---

# Flows and buttons

How a row counts is in `VISUAL-08`: a **fault** goes to `Found`, a **question**
to `Open`. The codes in the last column are the sources at the end.

## A process in steps

| Row | Sign | How to see it | Counts as | Not one when | Source |
| --- | --- | --- | --- | --- | --- |
| W1 | no way back to the step before | an image of the second step | fault | the step before cannot be undone, such as a payment already made | N1, G1, U1, P1 |
| W2 | what was typed is gone after going back | fill a step, go on, go back, then an image | fault | a password or a code | G1, G2, T1 |
| W3 | a step asks again for what an earlier step got, with the field empty | the images of both steps | fault | the repetition is the point (type it again to confirm), security asks for it, or the old value no longer holds | C1 |
| W4 | the step shown as current, or the total, is wrong | the step mark against the step on the screen, on every step | fault | the total changes because an answer added steps | N1, T1 |
| W5 | help or another layer covers the fields it explains | open the help, then an image | fault | | N1 |
| W6 | three steps or more, and nothing tells where the person is | an image of a middle step | question | | N1, U1, T1; G1 disagrees |
| W7 | a later step opens before the ones it depends on | click a later step in the list | question | the steps are independent or optional | N1, P1 |
| W8 | a long process has no way to leave and continue later, or leaving loses the data with no warning | the controls of a middle step | question | the process is short | N1, N5, P1 |
| W9 | the last step sends without showing the answers | an image of the last step | question | the process is one or two short steps | G2, P1 |

A list of steps that folds into a menu or a "2 of 5" at 320 is not a sign: P1
does it, and G1 reports that long lists do not fit small screens.

## Confirm and cancel buttons

| Row | Sign | How to see it | Counts as | Not one when | Source |
| --- | --- | --- | --- | --- | --- |
| B1 | a dangerous action has the focus when the dialog opens, so Enter runs it | `take_snapshot` right after it opens, with no key pressed | fault | | N2, N4 |
| B2 | the same pair is in one order here and in the other order there | the images of this run | fault | the two screens belong to different platforms | N2 |
| B3 | the button does not name its action: "OK" or "Yes" where "Delete file" fits | the image | question | the dialog only informs, and has one button | N2, N4, M1, G3 |
| B4 | a dangerous action sits against a harmless one, with the same look | the distance between the boxes, and the image | question | under 24 px it can break `A11Y-12` | N3 |
| B5 | two buttons or more look like the main one | the image | question | | G3, P1 |

A red, filled "Delete" as the final confirmation is not a sign of B1: G3 uses
that look for it. B1 is about the focus, not the color.

## Where the sources disagree

- **Confirm first or cancel first.** N2 accepts both and asks for the
  convention of the platform. M1 puts confirm on the left; N2 reports that
  Apple puts it on the right. An order alone is not a sign; B2 or a
  difference from the reference is one. N2 also suggests confirm first on the web
  because most people were on Windows. Inference: that reason is weak now,
  because it rests on the desktop share of 2008.
- **"Next" or the name of the next step.** N1 asks for the name, G1 for
  "Continue", P1 uses "Next". None of the three is a sign.
- **Showing the steps.** N1, U1 and T1 show them. G1 starts without them and
  tells of a service that removed its 12 steps with no change in completion.
  In 32 web survey experiments, a steady progress bar did not significantly
  reduce drop-off (S1). That is why W6 is a question.
- **Whether the process should be in steps at all** depends on who uses it and
  how often (N1), which an image does not show.

## Sources

Guidance from experts and design systems, except S1, a study, and C1, a
standard.

| Code | Source | Date |
| --- | --- | --- |
| N1 | [NN/g, Wizards](https://www.nngroup.com/articles/wizards/) | 2017-06-25 |
| N2 | [NN/g, OK-Cancel or Cancel-OK?](https://www.nngroup.com/articles/ok-cancel-or-cancel-ok/) | 2008-05-26 |
| N3 | [NN/g, Consequential options close to benign options](https://www.nngroup.com/articles/proximity-consequential-options/) | 2021-02-14 |
| N4 | [NN/g, Confirmation dialogs](https://www.nngroup.com/articles/confirmation-dialog/) | 2018-02-18, reviewed 2026-08-07 |
| N5 | [NN/g, Cancel vs Close](https://www.nngroup.com/articles/cancel-vs-close/) | 2019-09-01 |
| G1 | [GOV.UK, Question pages](https://design-system.service.gov.uk/patterns/question-pages/) | none shown |
| G2 | [GOV.UK, Check answers](https://design-system.service.gov.uk/patterns/check-answers/) | none shown |
| G3 | [GOV.UK, Button](https://design-system.service.gov.uk/components/button/) | last change 2026-07 |
| U1 | [USWDS, Step indicator](https://designsystem.digital.gov/components/step-indicator/) | last change 2025-02-14 |
| P1 | [PatternFly, Wizard](https://www.patternfly.org/components/wizard/design-guidelines/) | none shown |
| M1 | [Microsoft, Dialog controls](https://learn.microsoft.com/en-us/windows/apps/design/controls/dialogs-and-flyouts/dialogs) | updated 2026-07-17 |
| T1 | [W3C WAI, Multi-page forms](https://www.w3.org/WAI/tutorials/forms/multi-page/) | updated 2019-07-27 |
| C1 | [WCAG 2.2, 3.3.7 Redundant Entry](https://www.w3.org/WAI/WCAG22/Understanding/redundant-entry.html), level A | updated 2025-09-17 |
| S1 | [Villar, Callegaro and Yang, progress indicators in web surveys](https://doi.org/10.1177/0894439313497468); only the abstract was read | 2013 |
