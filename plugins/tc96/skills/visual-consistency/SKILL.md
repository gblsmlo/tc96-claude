---
name: visual-consistency
description: 'Finds and fixes what is uneven in a UI: cards of different heights in a row, titles and footers that do not line up, trailing icons or values at a different place on each row, spacing, font sizes, radii or shadows off the project''s scale, same-role buttons or fields of different sizes, number columns that do not align. Measures the running local app, takes each value from the project''s tokens or its most used one, fixes the component that repeats the fault and measures again. A question changes no file. Use when someone says a layout looks messy, ragged or inconsistent, or asks to align or tidy it: "line up these cards", "the icons sit at a different spot on every row", "the spacing feels random", "find inconsistencies in the settings screen", "os cards estão desalinhados", "padroniza os espaçamentos". Not for whether a finished change looks right (visual-judge), why a screen misbehaves (bug-hunter), new components (react), stories (sb-writer), or a new look or palette.'
version: 1.0.0
defines: [CONSIST]
rules:
  - A11Y@^1
  - BROWSE@^1
  - EVID@^1
allowed-tools:
  - "Bash(bash ${CLAUDE_SKILL_DIR}/scripts/measure.sh *)"
  - "Bash(bash ${CLAUDE_SKILL_DIR}/../browser-inspector/scripts/browser.sh *)"
tags:
  - skill
  - ui
---

# visual-consistency

Make things that play the same role look the same and line up, with the values the project already has.

| Asked to | Mode | Changes files | Steps |
| --- | --- | --- | --- |
| "what is inconsistent here", "review the layout of X" | review | no | 1 to 5, then the report |
| "line up", "tidy", "standardize the spacing of X" | fix | yes | 1 to 7, then the report |

## References

| File | Holds | Read at |
| --- | --- | --- |
| [references/defects.md](references/defects.md) | the defects by family: how each shows in the measures or the code, its fix, when it is not a defect | step 4 |
| [references/fixes.md](references/fixes.md) | the CSS of the fixes that are easy to get wrong, with their Tailwind classes | step 6 |
| [commands.md](../browser-inspector/references/commands.md) | the browser: open, reach a state, fake an answer, take a screenshot | step 3 |
| [browser-inspector](../browser-inspector/SKILL.md) | the lines of `BROWSE-*` | step 3 |
| [Accessibility](../../docs/foundations/accessibility.md) | the lines of `A11Y-*`; the project's `docs/foundations/accessibility.md` first | step 4 |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| No screen, component or folder named | Ask which one. A whole app is done one screen at a time, shared components first. |
| The app does not run here, or Chrome is missing | Work from the code. Each finding says `read in the code, not seen`, and the report says that nothing was measured. |
| "Make it prettier", a new look, a palette | Not this skill: say what is uneven, and ask for the design. |
| Whether the result is right | The skill `visual-judge`, which did not build it (`CONSIST-12`). Its input goes in the report. |
| Contrast, keyboard, names of controls | A finding with its `A11Y-*` ID; the fix is not made here, except size and reflow (`A11Y-12`, `A11Y-14`). |
| A page that is wrong and not uneven | The skill `bug-hunter`. |

## Steps

1. **Fix the scope.** The screen or component, its states (loaded, empty, loading, error, long content) and two widths, 1280 and 320 (`A11Y-14`). Keep `git status --short`.
2. **Read what the project decided** (`CONSIST-02`). Tokens: the Tailwind theme, CSS variables, a theme file. Shared components: the UI package or folder. Then the names of the documented variants. Write down the scale of spacing, type, radius and shadow; none found is a result too.
3. **Look and measure.** Reuse the server that answers, else start the dev command in the background and stop it at the end. Then, one call per command:

   ```sh
   bash ${CLAUDE_SKILL_DIR}/../browser-inspector/scripts/browser.sh start
   bash ${CLAUDE_SKILL_DIR}/../browser-inspector/scripts/browser.sh new_page <url>
   bash ${CLAUDE_SKILL_DIR}/../browser-inspector/scripts/browser.sh emulate <page> --viewport 1280x800x1
   bash ${CLAUDE_SKILL_DIR}/../browser-inspector/scripts/browser.sh take_screenshot <page> --filePath before-<state>-1280.png
   bash ${CLAUDE_SKILL_DIR}/scripts/measure.sh items <page> '<css selector of the repeated element>'
   bash ${CLAUDE_SKILL_DIR}/scripts/measure.sh values <page> '<css selector of the screen>'
   ```

   Run `items` once for each thing that repeats: cards, rows, buttons of one role, fields. Open each screenshot with the Read tool. Repeat at `320x800x2`, with no `mobile` option, which hides overflow. In fix mode, copy the before images from the folder that `start` printed to a temporary folder: the next start empties it.
4. **Name the defects.** Go through [defects.md](references/defects.md), cards and rows first. A `DIFFER` line is a question, not a finding: apply `CONSIST-01` and `CONSIST-03`. One cause is one finding, with every place it shows.
5. **Rate each one.**

   | | Means |
   | --- | --- |
   | broken | text cut, content that overflows, a control too small to hit (`A11Y-12`) |
   | uneven | seen without looking for it |
   | minor | found only by measuring |

   And who decides: `set`, when the project's token or its most used value gives the answer; `ask`, when the fix needs a value, a grouping or a direction the project has not chosen.
6. **Fix the `set` ones**, broken first, at the place that repeats the fault (`CONSIST-05`). The `ask` ones stay as questions, each with a proposal. Then run the project's checks: types, lint, tests, stories of the component.
7. **Measure again**, the same selectors, states and widths, with an after image of each. `aligned` or `the same` where the finding was, and nothing new: done. Still different, or something else moved: undo and go back to step 4. Look also at one other screen that uses each shared component changed. Stop the browser and what was started, and compare `git status --short` with step 1.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails silently), the rule, and why.

- **`CONSIST-01`** decision. A defect is a difference between things with the same role, or a value off the project's scale. One element that could look better is not one. Why: taste has no end, and a tidy-up that redesigns is refused.
- **`CONSIST-02`** decision. A value comes from the project: its token first, else the one most elements of that role use. With neither, it is a question. A generic scale is never brought in. Why: a second scale is one more inconsistency.
- **`CONSIST-03`** decision. These differences stay: documented variants, a masonry layout, a hairline of 1 px, a pill or a circle, a nudge of 1 or 2 px that centers a glyph by eye, a size that belongs to an image. Why: evening them out breaks what someone chose.
- **`CONSIST-04`** trap. The measures are taken with uneven content: the shortest and the longest real text, a missing optional part, one item and many. Why: with equal sample data every layout lines up.
- **`CONSIST-05`** decision. The fix goes in the component or container that repeats the fault, never in each use; for a shared one, its other uses are listed in the report. Why: a class added at one use is the next inconsistency.
- **`CONSIST-06`** trap. `margin-top: auto` lines up only the last part of a card. When the parts between also need to line up, the row tracks belong to the grid, each card takes them with `subgrid`, and each part names its row. Why: the footers match and the titles do not, and a card with no subtitle moves the rest up one row.
- **`CONSIST-07`** trap. Text that shrinks beside a fixed element has `min-width: 0`, and so does each flex or grid parent between it and the row. Why: without it the ellipsis does nothing and a long name pushes the icon out, which short sample data hides.
- **`CONSIST-08`** decision. The space between siblings has one owner, the `gap` of their parent. Why: a margin beside a `gap` adds up, and it stays behind when the item moves.
- **`CONSIST-09`** trap. A price, a name a person must tell apart, a number or an error is not cut to even a layout; it wraps. Other text that is cut can be read in full with a keyboard and by touch, which `title` alone does not give. Why: the row looks right and the information is gone.
- **`CONSIST-10`** decision. A column of quantities aligns to the end, heading included, with `tabular-nums` and one number of decimals; an identifier, a year or a code aligns to the start. Why: digits that line up are compared at a glance.
- **`CONSIST-11`** trap. A fix counts only after the same measure at both widths and in every state of step 1. Why: a change that lines up the wide screen often overflows the narrow one, and no build fails.
- **`CONSIST-12`** decision. This skill reports what it measured and gives no verdict on its own work. Why: whoever built it sees what was meant (`EVID-05`).

## Report

```text
visual-consistency <review|fix>: <screen or component>; states <list>; widths <list>
Scale:     <where the values come from: token file, or most used; what has no scale>
Findings:  <broken|uneven|minor> — <file:line> — <defect> — <measure> — <rule ID, if one> — <set|ask>
Fixed:     <file:line> — <change> — <measure before → after>              # fix
Shared:    <component changed> — <other screens that use it> — <looked at | not looked at>   # fix
Checks:    <types, lint, tests, stories: result>                          # fix
Left:      <difference seen and kept> — <why, CONSIST-03>
Ask:       <question> — <proposal>
Not seen:  <state or width not reached, and why>
To judge:  <url>; goals <one per fix, as a person would see it>; states and how to reach them; widths; before <image paths>   # fix, for visual-judge
Running:   <nothing | what and why>
```

A section with nothing to say is left out, except `Not seen` and `Running`. No finding: say that the screen is consistent, with what was measured.
