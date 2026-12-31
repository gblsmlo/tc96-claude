---
description: What each group is, with its source and a yes-or-no test; which story exists, in which group, under which name; the plan table.
---

# Decision matrix: which story, in which group, under which name

Used to plan new stories and to judge existing ones. The answer starts as
"no story": a story exists only when one test of § 2 says yes. A test is
answered from the component's source, its DOM or a measure, never from how
the story looks or what a prop is called.

## Contents

1. What each group is
2. The questions, in order
3. Two differences
4. No story
5. The name
6. The plan
7. Layouts: the placement test, and Compositions
8. States: the closed list
9. Often confused
10. Sources

## 1. What each group is

| Group | It is | It is not |
| --- | --- | --- |
| Default | the component with the args most callers pass | a demo of every prop |
| Compositions | the same shell with **another body made of the component's own parts** (rows, items, tiles) | product data, a body made of another component, one part added to the body `Default` has |
| States | a condition that changes **while the component is on the page**, by the user or by a process, and leaves it the same component | a value the caller declares once |
| Sizes | the same drawing at another scale, set by a prop that names a scale (`size`, `density`) even when it only changes the width | another number of columns, a width set by another prop |
| Variants | the same parts in the same places with **another paint**: color, border, background, shadow, radius | a part that appears, goes or moves |
| Layouts | another **placement of the same items**, done **by the component** through a prop | what the caller puts in the body (`children`, a slot), a part left out, an alignment, a style |
| Behaviors | what the component itself does **after a user event** | what a render already shows, a measure, what the content placed inside it does (plays.md § What to prove) |

Measures is not a group: it is a test file out of the sidebar
(architecture.md § The measures file).

A declared prop that is none of these has no story. It is a control of
`Default`.

`Default` shows the main content of the component (the rows of a table, the
properties of a record). When the existing one does not, it takes that content;
a story that only adds it is not a Layout.

Storybook uses "state" for anything a story renders, its "primary" button
included, and Figma puts sizes and states among the variants. Here each word
has the one meaning of the table.

## 2. The questions, in order

Ask from 0 to 7 and stop at the first that decides.

| # | Ask | Yes | No |
| --- | --- | --- | --- |
| 0 | Is the component of the title in the story's DOM, and is the difference on something **it** draws? | go on | not a story of this title: § 4 |
| 1 | Does the difference need a user event to exist (click, key, typing, pointer, focus by Tab)? | Behaviors | go on |
| 2 | Is the condition in the list of § 8, set the way § 8 says, on the element § 8 asks for? | States; without the pseudo-states addon a pointer or keyboard look is not delivered (project note 5) | go on |
| 3 | Is it a value of a prop that names a scale (`size`, `density`), whatever it scales? | Sizes | go on |
| 4 | Is it a value of a prop with a closed set, and does it change color, border, background, shadow or radius while the same parts stay in the same places? A value that changes only a width is a no. | Variants | go on |
| 5 | Does it pass the three checks of § 7? | Layouts | go on |
| 6 | Does only the body change (`children` or the slot of the content), and does it pass the three checks of § 7, Compositions? | Compositions | go on |
| 7 | None of the above | — | no story: § 4 |

- **Whose prop.** For questions 3 to 5 the prop belongs to the component of the
  title, or to one of its parts, so not to a second component
  (architecture.md § A second component, or a part). A second component the
  story places in `children` or a slot, or that declares the prop itself, is judged
  under its own title, also when the component of the title passes the value on.
- **What is judged is the prop, not the story as written.** Take `Default`,
  with its main content (§ 1), and change that one prop. The answer is what
  changes there. What an existing story changes besides is § 3.
- One value, one state or one placement per story, and never the default
  one: `Default` shows it.
- A story differs from `Default` by exactly one thing. Two things: § 3.
- A hover, focus-visible or pressed look is a state of § 8 forced by
  `parameters.pseudo`; what a script does on hover or focus (a tooltip
  opens) is question 1.
- A size set by a class or a CSS variable the component documents counts as
  a value of question 3.
- A look or scale prop of a part (`variant` of `DialogFooter`) is asked for
  the part and named part then value (`FooterOutline`).

## 3. Two differences

"Two stories" means one in each group, each differing from `Default` by
its own thing.

| The story has… | …and a layout | …and a variant | …and a size | …and a state |
| --- | --- | --- | --- | --- |
| **a `play`** | one Behaviors story rendering that layout | one Behaviors story with that arg | one Behaviors story with that arg | one Behaviors story (`DisabledIsSkippedByTab`) |
| **a layout** | — | two stories | two stories | two stories |
| **a variant** | | — | two stories, never `SmallDestructive` | two stories |
| **a size** | | | — | two stories |

Not a second difference:

| The story also sets | Because |
| --- | --- |
| what a state needs to be accessible: the error text linked by `aria-describedby` in `Invalid`, the `aria-label` of an icon-only size | it is part of that state, set the way a caller sets it |
| `defaultOpen` on something that opens (a dialog, popover, sheet, menu, select), in any story but `Open` itself | the reader has to see the content (story-rules.md § Things that open) |
| another prop's value without which the value does not show (a height only a vertical separator takes) | the group file's meta sets it in `args` for the whole file |

- Two values of the same kind (two look props, two states): one story per
  value.
- This table plans new stories. An existing story with a `play` outside
  Behaviors keeps its own group and gives the `play` to a new Behaviors
  story (review.md § 3, row 21).
- A play that compares values side by side (each size taller than the
  last): one story of the measures file on a fixtures composition; each value keeps
  its own story.

## 4. No story

| The item | Instead |
| --- | --- |
| The default value of a prop | `Default` shows it |
| A part left out or added by a prop (`title`, `count`, `footer`, `icon`, `collapsible`) | a control of `Default`. What it changes in role, name or presence is a contract test (below) |
| An alignment, a gap, a number of columns, a side of a label | a control of `Default` |
| Another body that is not a composition of § 7: other records, a body made of another component, product content | none here; the block or page that has this content |
| A difference drawn by another component (a filter trigger with a count, a badge with a color, a disabled button) | a story of that component when it has its own folder (architecture.md § A second component, or a part); a contract test when it has none |
| Sections or headings between the same items | `Default` or the block that has them: the items keep their placement (§ 7) |
| A prop the reader only changes: `as`, `render`, `asChild`, the `type` of an input | a control of `Default` |
| A condition only the story's composition sets | none |
| A mark or state the component does not draw | a component suggestion, with file and line |
| The opposite of what the headless library does by default | a component suggestion |
| A screen's arrangement, product data, domain rules | the page or block that owns it |
| A playground | the controls of `Default` |
| Side by side (`All`) | none of your own; one the file already has is kept, first in Variants or Sizes, as architecture.md § Tags says |
| Text cut, a part pushed out, a size or a position, with no user event | a measure, out of the sidebar (architecture.md § The measures file) |

A **contract test** renders the component outside Storybook and checks what a
prop gives: a role, a name, a part present or absent, which of two props
wins. The skill does not write it. The report lists each one owed under "Not
delivered", with the prop and what to check.

## 5. The name

| Group | Name it | Examples | Never |
| --- | --- | --- | --- |
| Default | `Default` | | `Primary`, `Basic`, `Playground` |
| Compositions | the kind of body, by the part that repeats in it | `List`, `Metrics`, `Fields` | a purpose (`LinkedDocuments`), the part's full name (`RecordGroupItems`), an amount |
| Layouts | the placement, from the list of § 7; a region that moved: region, then where | `Grid`, `Columns`, `PanelOnRight` | `Without<Part>`, `With<Part>`, `Untitled`, an alignment, a purpose (`LaunchChecklist`), a kind of content (`Metrics` is a composition) |
| Variants | the value; part then value for a part | `Secondary`, `FooterOutline` | the component (`ButtonSecondary`) |
| Sizes | the value | `Small`, `Large` | |
| States | the name of § 8; part then state for a part | `Disabled`, `Open`, `Hover`, `DisabledOption` | any name out of § 8, the prop (`DefaultOpen`, `IsDisabled`) |
| Behaviors | what happens, as a present-tense sentence that matches the proof | `ClosesOnEscape`, `DisabledIsSkippedByTab` | a bare state, a prop (`Controlled`), a step (`ClickTest`) |

- Never, in any group: the component's name, a number as a counter
  (`Example2`), `Test`, `Demo`. A size whose value is a number is `Size`
  and the value (`Size16`).
- A value whose name is a JavaScript global (`Error`, `Map`, `Set`) is the
  value followed by the prop's word (`ErrorVariant`), since a linter
  rejects shadowing it.
- An icon with no text is no story of its own. A component with a size for
  it (`size="icon"`) shows it in Sizes.

## 6. The plan

One row per item, before any file is written or moved. "Decided by" quotes
the question and the evidence; a row without evidence is not decided.

| Item | Decided by | Group | Story |
| --- | --- | --- | --- |
| `variant="destructive"` | 4: `variants.ts:12` changes background and text only | Variants | `Destructive` |
| `disabled` | 2: `disabled` on the root `button` | States | `Disabled` |
| Tab skips the disabled button | 1: needs Tab | Behaviors | `DisabledIsSkippedByTab` |
| hover look, no pseudo-states addon | 2 | — | not delivered: needs the addon |
| metric tiles in place of rows | 6: the pattern exports the tile, `core.ts:210`; `children` takes it | Compositions | `Metrics` |
| `title` left out | 7: a part goes | — | control of `Default`; contract test owed: no `region` role |

## 7. Layouts: the placement test, and Compositions

**A Layout is about the shell.** The shell is the element of the component that
holds the items and places them: a grid shell puts its children in a grid, a
list shell in a list. What each child draws is composition, or another
component, and never makes a Layout of the shell. A shell with no prop that
changes how it places its children has no Layouts file.

The items are what the component
repeats (rows, cards, tabs, options, tiles). A component that repeats nothing
is asked about its regions: the parts that hold other parts (a header, a body,
a side panel).

A Layout passes the three:

| # | Check | How |
| --- | --- | --- |
| 1 | The same items, or the same regions, as `Default` when only that prop changes: same number, same content | the source, or both renders |
| 2 | Another placement of the table below, or a region on another side | measure the box of each item: its left and top edges |
| 3 | A prop of the component, or of a part that is not a second component, sets it (§ 2, Whose prop) | the source, `file:line`; a class is a no. Keep `children` and every slot as in `Default`: when the drawing changes only by swapping them, it is content, also when that content is a grid or a list made of the component's own parts, and also when a schema fills it |

| Placement | The boxes of the items | Name |
| --- | --- | --- |
| one per line | one left edge, a new top for each | `List` |
| on one line | one top edge, a new left for each | `Row` |
| lines of several | several left edges, repeated on each line | `Grid` |
| a column per group | one left edge per group, items stacked in it | `Columns` |
| shared columns | one record per line, its parts in columns common to all; role `table` or `grid` | `Table` |
| by depth | one per line, the left edge moves with the depth; role `tree` or `treegrid` | `Tree` |
| by date | the place comes from a date or an hour | `Calendar`, `Timeline` |

- "Rows" and "list" are one placement. Two stories that measure the same are
  one Layout, whatever the item looks like.
- A list in sections is still one per line: grouping is not a placement. One
  column per group is `Columns`.
- One column of tiles is one per line: `List`.
- The same placement with another number of columns, another gap or another
  alignment inside the item is not a second Layout.
- The placement `Default` already has gets no story.
- No candidate passes: no Layouts file, and the plan says so.

**A Composition is about the body.** The shell stays the one of `Default` and
only the body is swapped. It passes the three:

| # | Check | How |
| --- | --- | --- |
| 1 | The shell takes a body: `children`, or the slot that holds the content | the source, `file:line` |
| 2 | The body is made of parts of this component: its own source folder exports them, and `subcomponents` lists them | the exports; a body made of another component is a no |
| 3 | The part that repeats is another one than in `Default` | the parts of both bodies: rows and tiles are two bodies, three rows and nine rows are one |

- One story per kind of body, on the facts `Default` shows, so the reader
  compares the parts and not the data. The description says when to choose it.
- The shell keeps the args of `Default`. A composition has no `play`: what a
  part does on an event is a Behaviors story.
- The kind of body `Default` has gets no story. The same body filled by a
  schema or by props is that body: no second story.
- No candidate passes: no Compositions file, and the plan says so.

## 8. States: the closed list

A name out of this list is not a State.

| Story | Set by | What the platform calls it | Kind |
| --- | --- | --- | --- |
| `Disabled` | `disabled`, `aria-disabled` | `:disabled`, `aria-disabled` | interaction |
| `ReadOnly` | `readOnly` | `:read-only` | interaction |
| `Invalid` | `aria-invalid` | `:invalid`, `aria-invalid` | value |
| `Checked`, `Indeterminate` | `defaultChecked`, `indeterminate` | `:checked`, `:indeterminate`, `aria-checked` | value |
| `Selected` | the prop that selects | `aria-selected`, `:checked` on `option` | value |
| `Pressed` | the prop that presses | `aria-pressed` | value |
| `Current` | the prop or the path | `aria-current` | value |
| `Open`, `Closed` (the one `Default` is not) | `defaultOpen` | `:open`, `:popover-open`, `aria-expanded` | display |
| `Loading` | `loading` | `aria-busy` | process |
| `Hover`, `FocusVisible`, `Active` | `parameters.pseudo` | the same pseudo-classes | pointer and keyboard |
| `Empty`, `NoResult`, `NotFound`, `NoPermission`, `Failed` | the data the component received, or the prop that names the outcome (`kind`) | none: custom states (`:state()`) | process |

- **On which element.** The root of the title's component, or the element it
  draws to carry that attribute (the trigger of a disclosure). A part counts
  only when its role is one of `option`, `tab`, `menuitem`,
  `menuitemcheckbox`, `menuitemradio`, `radio`, `row`, `gridcell`, `treeitem`:
  the user meets it only inside the component. The state of any other part (a
  button, a field, a badge, a line of a list) is the no of question 0, also when
  a prop of the component passes it on (`submitDisabled`).
- **One story per state.** The same state with other content, with fewer
  items or on one row is not a second story.
- **Declared is not a state.** ARIA separates states from properties, "essential
  to the nature of a given object". `required`, `multiple`, `orientation`,
  `collapsible`, a title, a count and an alignment are properties.
- **The outcomes of a request have no native name.** They are here because a
  process puts the component in them while it is on the page. Both hold for a
  yes: the component has a prop for it (`empty`, `error`, `kind`) or takes the
  list that can be empty, and it draws a message of its own for it. `Empty`:
  there is no record. `NoResult`: there are records and the search matches
  none. `NotFound`: the address names a record that does not exist.
  `NoPermission`: this person cannot see it. `Failed`: the load or the save
  went wrong.
- **A state shown only inside something closed.** When the thing that opens
  has no `defaultOpen`, the state needs an event: a Behaviors story when the
  event is part of what is proved, a contract test when it is only the way in.
- A state the component does not ship is not delivered: a component
  suggestion.

## 9. Often confused

| The case | Looks like | It is | Decided by |
| --- | --- | --- | --- |
| no title, no header, no footer | State, Layout | no story | 7: a part left out |
| cannot be folded (`collapsible={false}`) | State | no story | § 8: declared, not reached |
| values aligned to the end | Layout, Variant | no story | § 7 check 2: the rows did not move |
| one column of tiles in place of two | Layout | no story | § 7: a number of columns |
| loading with no rows yet | a second State | no story | § 8: one per state |
| one line of a description list loading | State | no story here | § 8: the line has none of the roles |
| the add button disabled | State | no story here | 0: the button draws it |
| a filter with values chosen | State | no story here | 0: the filter draws it |
| records in sections | Layout | no story | § 7: still one per line |
| the same records in tiles side by side, by `layout="grid"` | Variant | Layout `Grid` | § 7: the component moved them |
| tiles or a list put in `children` in place of rows, all parts of the component | Layout | Compositions | 6: the caller put them there, the shell placed nothing |
| a checklist, a chart or a form put in `children` | Composition | no story | § 7, Compositions check 2: another component |
| the same lines drawn from a schema | Layout | no story | § 7: the placement `Default` has |
| a long label cut before its value | Behavior | Measures | 1: no user event |
| a panel with a background in place of none | Layout | Variant | 4: paint |
| the properties above the text in place of beside it, by a `layout` prop | Variant | Layout `PropertiesOnTop` | § 7: a region on another side |
| a wider or a narrower card, by a prop that names no scale | Variant, Size | Measures, when the width matters | 4: only a width |
| a period toggle, a link or a menu put in `action` | Composition | no story | 6: one part added, the body is the one of `Default` |
| a list that folds inside each card of a family | a Behavior of each card | one Behaviors story, of the part that folds | § 2, Whose prop |
| a rise, a fall or a value past its limit, read from the number | State, Variant | contract test | § 8: no list, no prop names it |
| several cards on one screen | Composition | the block or page that has them | § 4: product content |
| whole examples a decision record of the project keeps (an ADR) | no story | Compositions, when they are the shell with its own parts | the record, quoted by file and line in the plan |

## 10. Sources

- State and property: [WAI-ARIA 1.2, glossary and § 6.1](https://www.w3.org/TR/wai-aria-1.2/).
  A state is "a dynamic property expressing characteristics of an object that
  may change in response to user action or automated processes". Its ten states
  are `aria-busy`, `-checked`, `-current`, `-disabled`, `-expanded`, `-grabbed`,
  `-hidden`, `-invalid`, `-pressed` and `-selected`. It also says the
  difference in frequency "is not a rule".
- Pseudo-classes: [HTML Standard](https://html.spec.whatwg.org/multipage/semantics-other.html#pseudo-classes)
  and [MDN](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/Selectors/Pseudo-classes).
  Having one is not enough: `:required` and `:heading` are pseudo-classes too.
- `ReadOnly`: ARIA lists `aria-readonly` as a property and HTML has
  `:read-only`. Inference: a State, because ARIA counts "user interaction
  possibilities" as state data.
- Custom states: [MDN, `CustomStateSet`](https://developer.mozilla.org/en-US/docs/Web/API/CustomStateSet).
- Layout: [React Aria, Virtualizer](https://react-aria.adobe.com/Virtualizer)
  ("Layout objects to determine the position and size of each item": list,
  grid, waterfall, table) and
  [UICollectionViewLayout](https://developer.apple.com/documentation/uikit/uicollectionviewlayout)
  ("determines the placement of cells"). In both, as in `<GridList
  layout="grid">`, the items stay and the container places them.
- The shell places, the child draws: [CSS Display 3](https://www.w3.org/TR/css-display-3/),
  where the inner display type of a box is "dictating how its descendant boxes
  are laid out".
- Grouping is not a layout there: React Aria makes it a section of the
  [GridList](https://react-aria.adobe.com/GridList), and UIKit a list
  [appearance](https://developer.apple.com/documentation/uikit/uicollectionlayoutlistconfiguration-swift.struct/appearance-swift.enum).
- Composition: [Storybook, Stories for multiple
  components](https://storybook.js.org/docs/writing-stories/stories-for-multiple-components)
  is about components "designed to work together", with `subcomponents` for the
  child that lives "only as part of the parent component". A group of its own,
  limited to the parts of the component, is a decision of this skill.
- `Row`, `Columns`, `Tree`, `Calendar` and `Timeline` are this skill's names
  for placements those sources do not list.
- Variant: no standard defines it. [MUI](https://mui.com/material-ui/react-button/)
  keeps `variant` apart from `size` and `disabled`;
  [Figma](https://help.figma.com/hc/en-us/articles/360056440594-Create-and-use-variants)
  puts states and sizes in it. The narrow meaning is a decision of this skill.
- Storybook's wider "state": [What's a story](https://storybook.js.org/docs/get-started/whats-a-story).
