---
description: How a play is written, what to prove per kind of component, and when a play is weak.
---

# Plays: proving a guarantee

How a `play` is written, what to prove for each kind of component, what
the test browser does differently from a user, and when a play is weak.
Read it whole before writing or judging the first `play` of a component.

## The rules of a play

| About | Rule |
| --- | --- |
| Scope | One flow per story: a user event, what it causes, and the event that undoes it. Two stories with the same args and the same event are one. No `step`. |
| What it never repeats | What a contract test covers (a role, a name, a part present), and what the component under it already proves (§ What to prove). |
| What it renders | What `Default`, a layout or a state renders, with the same args. A guarantee that needs more (a select inside a form) renders a harness component that adds only that (architecture.md § Where the render lives). |
| Imports | `expect`, `fn`, `fireEvent`, `waitFor`, `screen` from `storybook/test`; `canvas` and `userEvent` from the play context. |
| Finding elements | By role and accessible name, then label, then text; a test id last. An element with no role (`kbd`) by its text. Content in a portal (dialog, popover, sheet) through `screen`. |
| A visible element `getByRole` misses | Query it with `{ hidden: true }`, keep it so, and report an accessibility gap with file and line (an `aria-hidden` or `inert` ancestor, a `presentation` role). Still not found: read the roles and names the error prints. |
| Acting | Await every `userEvent` and `expect`. Assert where focus is before pressing a key. |
| Waiting | `findBy*` waits for an element so the play can act on it. It is never the proof: an `expect` says what has to be true of the element. |
| Callbacks | Each is an `fn()` arg, and every `fn()` the play reaches is asserted. A callback the component does not take is a story-only arg in the meta's `args` (csf.md), never a module-level `fn()`. |
| Assertions | Each can fail. An attribute only when the component sets it in answer to the play (`aria-selected` after a click) or from another input (`aria-current` from the path). |
| Never asserted | A class, a color, a shadow, a computed style, a label the story wrote, an attribute that mirrors an arg (`isActive` → `data-active`). |
| The mirrors allowed | An ARIA state attribute (`aria-disabled`, `aria-readonly`, `aria-required`, `aria-orientation`) once, first, in the story that proves that state's behavior. An arg that replaces a value the component sets by default (`role="status"` over the default `alert`), asserted with the default's absence. |
| Measuring | What a user notices: `toBeVisible`, a bounding box. A comparison (wider than the default) over an exact pixel value, unless that number is the guarantee. Only after motion stops. |
| Order or choice | Set up two candidates, so the wrong one can win. |
| A form | `onSubmit` calls `preventDefault()`: a native submit reloads the canvas. |
| The end | No popup left open: the accessibility check runs after the play. |
| The headless library | What it does by default is locked in as it is. |
| A bug | Reported, never locked in by a test. |

## Proving "blocked"

| The control | Proof | Name |
| --- | --- | --- |
| A natively disabled `button`, `input`, `select`, `textarea` | Tab lands on a neighbour button placed after it: `expect(next).toHaveFocus()`. A click proves nothing: React never calls `onClick` here. | `DisabledIsSkippedByTab` |
| A control that blocks the click itself (`aria-disabled`, a check in its handler) | `aria-disabled` asserted first, then `fireEvent.click` on it and the handler not called. | `DisabledIgnoresClicks` |
| A disabled item of a list, menu, select or tabs | What the headless library does. Usually it stays reachable by the arrow keys, is marked `aria-disabled` and is not selected. Read the source or run once before naming it. | `DisabledOptionIgnoresEnter` |

- The neighbour is a button, never a link with an `href`: Enter on it
  navigates the test frame and the run dies with
  `Browser connection was closed while running tests`.
- `userEvent.click` throws on an element with `pointer-events: none`, and
  the context's `userEvent` takes no options: use `fireEvent.click`.
- That an element lets the pointer through on purpose is proved by
  hit-testing: `document.elementFromPoint(x, y)` at its center returns the
  element under it.

## What to prove, by kind of component

First, who implements it. Read the component's source:

| The component… | Its stories prove |
| --- | --- |
| wraps the headless part itself (a `Menu` over the library's menu) | the rows below that the part implements |
| uses another kit component that has stories (a filter over `Menu`) | the link only: the event reaches the caller with the right values, once per callback. Arrow keys, Escape and focus are the stories of `Menu`. |
| adds a rule of its own (a group that stays closed while empty) | that rule |
| is a shell: it draws a frame around what the caller passes in `children` or a slot (a card, a panel, a widget) | what the shell does on an event: its menu reports the choice, its error state retries. What goes inside it (a period toggle in the header, a chart in the body) is proved in the story or the contract test of that component, never through the shell. |

| Component | Guarantees |
| --- | --- |
| Button | Click, Enter and Space call the handler. Disabled and loading: blocked. |
| Text input | Typing changes the value and calls `onChange`. Disabled: blocked. |
| Checkbox, switch | Click and Space toggle it and report the value. |
| Dialog, popover, sheet | Opens from its trigger. Focus moves inside. Escape closes it. Focus returns to the trigger. |
| Menu, listbox, select | Arrow keys move the active item. Enter selects. Escape closes. A letter moves to the matching item. A disabled item is not selected. |
| Tabs | Arrow keys move between tabs; Home and End go to the first and the last. A tab is activated as the headless part does it. A disabled tab is not activated. |
| List or table with data | The rows from the data are there. Sorting or filtering changes them. |
| Form | A valid submit calls the handler with the typed values. An invalid one shows the error and does not call it. |
| Any other | What its caller relies on that a render alone cannot show. |

## What the test browser does differently

| Situation | What happens | Do |
| --- | --- | --- |
| `userEvent.hover` | The CSS `:hover` does not apply. | Prove it through keyboard focus when the component shows it on focus too; list the hover as not verified. |
| Something animates or resizes | A measure taken during it passes or fails by timing. | `await Promise.all(el.getAnimations({ subtree: true }).map((a) => a.finished))`, then measure once, outside `waitFor`. |
| Motion driven by script frames (`getAnimations` is empty) | There is nothing to wait for. | Assert the end state the component sets (an attribute, visibility); do not measure. |
| A check inside `waitFor` | It stops at the first moment the callback passes, so "differs from the resting value" or a `.not` passes mid-transition. | Put inside only what holds at the end and never before: an exact final value, an element that appears. |
| A popup, tooltip or sheet | It animates in. | `await waitFor(() => expect(popup).toBeVisible())` before asserting on it or pressing a key. |
| The text of a popup | It can sit in a child element (a viewport, an arrow wrapper). | Query by the text. |
| The viewport | It can be as narrow as a phone; a component with a mobile mode renders that mode. | Set the viewport on the story. |
| A callback of a headless library | It can fire more than once for one action. | Assert it was called with the expected reason, not that it was the last call. |
| A cookie or storage the component writes | It stays for the next story. | Clear it as csf.md says ("What a story leaves behind"). |
| Random or time-based output | It differs on each run. | Never assert it by value; say the story's picture is not stable. |

Turning animations off for the tests is a preview change: recommend it;
it is made only on the person's yes (project.md § 5).

## Weak plays

A play is weak when it passes but proves less than its name says. A weak
play fails nothing, so it is found by reading.

| Weak | Write instead |
| --- | --- |
| A key pressed after a Tab that was never checked to land on the element | assert the focus, then press |
| An attribute that mirrors an arg, a class, a label the story wrote | the consequence: what the user can or cannot do |
| A color, a shadow or a computed style | a States story for the look; visibility or a bounding box for the effect |
| An exact pixel value where a comparison would do | the comparison |
| A measure read while something moves | wait for the motion, then measure once |
| A name that promises more than the proof (`…IgnoresClicks` on a natively disabled control) | the name of the proof (`…IsSkippedByTab`) |
| No user event in a Behaviors story | a contract test when it checks a role, a name or a presence; a measure when it needs the browser |
| A play that ends in `findBy*` | the `expect` that names the outcome |
| The same event with the same args as another story | one story |
| What the kit component under it already proves | removed, with the `file:line` of the story that proves it |
| What the content inside a shell does (a period toggle clicked in a story of the card) | removed, with the `file:line` of the story or contract test of that content; with none, the test is listed as owed and the play stays until it exists |
| A guarantee of § What to prove that the component implements and no play of its stories proves | the missing Behaviors story, named |

Not weak: a state or layout story with no `play`; a `pseudo` story, whose
look is listed as not verified. A `play` on a story outside Behaviors and
Measures is not weak either: it is a divergence (review.md § 3, row 21).
