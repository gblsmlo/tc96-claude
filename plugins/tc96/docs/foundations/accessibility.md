---
title: Accessibility
kind: foundation
version: 1.1.0
description: "The accessibility target (WCAG 2.2 AA), the usability a build can prove (keyboard paths, target size, reflow), which checks run at which layer (static, component, page), what fails the build, and the A11Y-* rules. Read before choosing or configuring an accessibility check, writing a keyboard test, or adding an exception."
origin: tc96-claude
local-changes: []
defines: A11Y
aliases:
  - a11y
  - usability
  - WCAG
---
# Accessibility

Where a project checks it and its exceptions: `TESTING.md`,
"Accessibility evaluations", and `STORYBOOK.md`,
"Accessibility exceptions". Its grade: `QUALITY_SCORE.md`. How each tool
runs the checks: the Storybook guide
([stack/typescript/storybook.md](../stack/typescript/storybook.md)), or,
without Storybook, the accessibility checks guide
([stack/a11y-checks.md](../stack/a11y-checks.md)).

## Contents

1. Target
2. Rules (`A11Y-*`)
3. Usability a build can prove
4. Checks by layer
5. Sources
6. History

## 1. Target

[WCAG 2.2](https://www.w3.org/TR/WCAG22/) level AA, for every page and
component a person reaches. A project that needs another level records it in a
decision record and changes this line.

## 2. Rules (`A11Y-*`)

- **`A11Y-01` Native elements first.** A button is a `<button>`, a link an
  `<a href>`; ARIA only where no native element exists, following the
  [ARIA Authoring Practices](https://www.w3.org/WAI/ARIA/apg/).
- **`A11Y-02` Everything works with a keyboard**, in a visible and logical
  focus order, with no trap.
- **`A11Y-03` Every control and image has a name** a screen reader announces;
  decorative images have an empty one.
- **`A11Y-04` Contrast meets AA:** 4.5:1 for text, 3:1 for large text and for
  the parts of a control a person must see.
- **`A11Y-05` State is not only color.** Errors, selection and status also
  have text or an icon with a name.
- **`A11Y-06` A form field has a label, and its error is tied to it** and
  announced.
- **`A11Y-07` Motion respects `prefers-reduced-motion`**; nothing flashes more
  than three times a second.
- **`A11Y-08` Automated checks run on every component state in CI**; they find
  part of the problems, so each page or process also gets a manual pass
  (keyboard and a screen reader) before it ships, recorded in `TESTING.md`.
- **`A11Y-09` An exception is a registry row** with the rule, why, an owner and
  a date to remove it.
- **`A11Y-10` The automated check runs the rules of the target level.** The
  engine's rule set is chosen up to the target, WCAG 2.2 AA included; the
  tags per tool are in its stack guide. An engine default that leaves the 2.2
  rules off does not meet `A11Y-08`.
- **`A11Y-11` A rendered check runs in a real browser.** Contrast, target
  size and reflow need layout; a check in a simulated DOM with no layout
  does not count for `A11Y-04`, `A11Y-12` or `A11Y-14`.
- **`A11Y-12` A pointer target is at least 24 by 24 CSS pixels**, or spaced
  that far from its neighbours (WCAG 2.5.8).
- **`A11Y-13` Each keyboard path is a test that can fail.** Every interactive
  component and every flow has one: Tab order, Enter and Space, Escape closes
  and returns focus to the control that opened it, arrows inside a composite
  widget (`A11Y-02`).
- **`A11Y-14` Content reflows at 320 CSS pixels wide** with no scroll in two
  directions, except content that needs two dimensions (a table, a map); each
  state is checked at that width (WCAG 1.4.10).
- **`A11Y-15` Page rules are checked on a page.** Landmarks, one `h1`, the
  page `lang` and `title` run in a check of a whole page (an end-to-end test or
  a page scan), not of a component alone, where they do not apply.
- **`A11Y-16` A violation fails the build.** The check fails on any violation
  of its rule set. A count of allowed violations, a minimum score below the
  maximum, or a level that only warns is an exception under `A11Y-09`.

## 3. Usability a build can prove

Usability here is the part a test can prove: a person can reach, see and
operate each state. Each item maps to a WCAG criterion at AA and to a rule
above.

| A person can | Rule | WCAG |
| --- | --- | --- |
| reach and operate everything with a keyboard | `A11Y-02`, `A11Y-13` | 2.1.1, 2.1.2, 2.4.3, 2.4.7 |
| hit a control with a finger or a pointer | `A11Y-12` | 2.5.8 |
| read a state on a narrow screen or at 400% zoom | `A11Y-14` | 1.4.10 |
| tell a state without color | `A11Y-05` | 1.4.1 |
| use the page with motion reduced | `A11Y-07` | 2.3.3 (AAA), 2.2.2 |

What no automated check proves: whether a flow makes sense, whether a label
is understood, whether a screen reader announces the right thing in order.
That is the manual pass of `A11Y-08`.

## 4. Checks by layer

| Layer | Runs on | Finds | Fails the build |
| --- | --- | --- | --- |
| Static | the source, at edit, commit and CI | markup a rule can read: a missing `alt`, a click with no key handler, an invalid ARIA attribute | the lint rule at `error` |
| Component | each state of a component, rendered in a browser | `A11Y-03` to `A11Y-06`, `A11Y-12`, `A11Y-13`, `A11Y-14` on that state | the check at `error` (`A11Y-16`) |
| Page | a page, reached as a person reaches it | `A11Y-15`, and what only appears in a whole flow | the same |

The static layer never stands alone: it sees the code, not what the browser
renders. A project with a component workshop runs the component layer there;
one without runs the rendered check inside its end-to-end tests, which also
cover the page layer.

## 5. Sources

- [WCAG 2.2](https://www.w3.org/TR/WCAG22/): 1.4.10 Reflow, 2.5.8 Target
  Size (Minimum), and the other criteria cited.
- [axe-core rule descriptions](https://github.com/dequelabs/axe-core/blob/develop/doc/rule-descriptions.md):
  the WCAG 2.2 rules "are disabled by default"; the reason for `A11Y-10`.
- [axe-core README](https://github.com/dequelabs/axe-core): "on average 57%
  of WCAG issues" found automatically, and `color-contrast` "known not to
  work with JSDOM"; the reasons for `A11Y-08` and `A11Y-11`.

## 6. History

Each entry says what changed and what a project must change to follow it.

### 1.1.0

Adds `A11Y-10` to `A11Y-16`: the WCAG 2.2 rule set, rendered checks in a
real browser, target size, keyboard paths as tests, reflow, page rules on a
page, and a violation as a failure. Adds § 3, usability a build can prove, and
§ 4, checks by layer. No rule changed meaning.

#### What a project must change

1. Add `wcag22aa` to the tags of every axe check (`A11Y-10`); fix or register
   what it finds.
2. Move any accessibility check that runs in jsdom or happy-dom to a browser,
   or stop counting it for contrast and target size (`A11Y-11`).
3. Give each interactive component and flow a keyboard test (`A11Y-13`) and a
   check at 320 CSS pixels (`A11Y-14`).
4. Turn every accessibility threshold or warning level into `error`, or
   register it (`A11Y-16`).

### 1.0.0

First version: the WCAG 2.2 AA target and `A11Y-01` to `A11Y-09`.
