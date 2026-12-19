---
description: Which story, in which group, under which name; the plan table.
---

# Decision matrix: which story, in which group, under which name

Used to plan new stories and to judge existing ones. Sections 1 to 5 are
asked in order for each prop value, state, arrangement and guarantee of
the component.

## 1. The group

Ask top to bottom. The first yes is the group.

| Group | Ask | It shows | `play` |
| --- | --- | --- | --- |
| Default | Is it the component with the args most callers pass? | the example to copy; one per component | no |
| Behaviors | Does it click, type, wait or measure to prove something? | one guarantee | always |
| Layouts | Does it move, add or drop a part or the content, or set a placement prop (`side`, `align`, `placement`, `orientation`)? | one arrangement | no |
| Variants | Does it set a look prop (`variant`, `tone`, `color`, `shape`, `radius`, the stacking order `topmost`)? | one value of that prop | no |
| Sizes | Does it set a scale prop (`size`, `density`)? | one value of that prop | no |
| States | Is the component disabled, loading, invalid, read-only, selected, empty, in error, open, hovered, focused or pressed? | one condition | no |

- No yes: section 4.
- A story differs from `Default` by exactly one thing. Two things:
  section 3.
- The group follows what a value changes, not the name of the prop:
  section 2.

## 2. What the item is

| The item | Stories |
| --- | --- |
| A value of a look prop | Variants: one per value other than the default. A second look prop is a second run in the same file, prefixed by the prop when names clash. |
| A value of a scale prop | Sizes: one per value other than the default. No scale prop and no documented size: no Sizes file. |
| A size set by a class or a CSS variable the component documents | Sizes: one per size its doc comment lists, set the way a caller sets it. A variable with no list of values: one per value the existing stories set, and the missing list is a component suggestion (API). |
| A value of a placement prop | Layouts, named by where things go (`PanelOnRight`). |
| An optional part left out, also when a boolean prop removes it | Layouts: `Without<Part>`. |
| The component placed inside another (a hint inside a button) | Layouts: a fixtures composition renders the other one. |
| A `variant` whose values swap the parts, not the look | Layouts, plus a component suggestion: split or rename the prop. |
| Content that stresses it (a long label, many items, a narrow box) | Layouts, only when the component wraps, truncates or scrolls it (`TruncatedLabel`). Otherwise none. |
| A condition a prop sets (`disabled`, `loading`, `invalid`, `defaultOpen`) | States, one per condition the component ships. |
| A state of a part (a disabled option, a selected item) | States, named part then state (`DisabledOption`). A part inside a popup: the popup opens by its prop. |
| A state set on a wrapper part (`defaultOpen` on a provider) | States, set in the story's inline `render`. |
| A hover, focus-visible or active look the component styles | States: `Hover`, `FocusVisible`, `Active`, one per pseudo-state, with `parameters.pseudo`. Without the pseudo-states addon: not delivered (project note 5). |
| A component that shows data | States: `Loading`, `Empty`, `Error` (filled is `Default`). One the component does not ship: not delivered, as a component suggestion. |
| A structural state that looks different in a layout | States: one per layout where it differs (`LoadingStackedFields`). |
| A mode prop (`collapsible`: `offcanvas`, `icon`, `none`) | A control of `Default`; States, one per condition it leads to (`CollapsedToIcons`); Behaviors, one for the change. |
| A prop with behavior and no look (`closeOnSelect`) | Behaviors: one story. No control. |
| Something the component sets when used (`data-focused`, `data-dirty`) | Behaviors. |
| Something that opens | By a click: Behaviors (`OpensOnClick`). By a prop: States (`Open`). |
| What a script does on hover or focus (a tooltip opens) | Behaviors. |
| A look or scale prop of a part (`variant` of `DialogFooter`) | Variants or Sizes of the root, named part then value (`FooterOutline`). The meta's `render` passes a story-only arg (`footerVariant`) to the part. |
| A look the component's own docs give through a class | Its group by what the look is; the class passed as the `className` arg; listed as not verified. |
| A guarantee the caller relies on | Behaviors: one story per guarantee (plays.md § What to prove). |

## 3. Two differences

"Two stories" means one in each group, each differing from `Default` by
its own thing.

| The story has… | …and a layout | …and a variant | …and a size | …and a state |
| --- | --- | --- | --- | --- |
| **a `play`** | one Behaviors story rendering that layout | one Behaviors story with that arg | one Behaviors story with that arg | one Behaviors story (`DisabledIsSkippedByTab`) |
| **a layout** | — | two stories | two stories; a size that drops a part is one Sizes story | a look state: two stories; a structural state that differs in this layout: one States story |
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
  story (`storybook-audit` row 21).
- A play that compares values side by side (each size taller than the
  last): one Behaviors story on a fixtures composition; each value keeps
  its own story.

## 4. No story

| The item | Instead |
| --- | --- |
| The default value of a prop | `Default` shows it |
| A prop the reader only changes: `as`, `render`, `asChild`, the `type` of an input | a control of `Default`. Exceptions: a guarantee to prove is a Behaviors story; a state reachable only through it (a badge rendered as a disabled button) is a States story with an inline `render`; a composition with another child (a field with a textarea) is a Layouts story. |
| A playground | the controls of `Default` |
| A condition only the story's composition sets (a story-only arg that reaches no prop) | none, unless it rearranges the composition (Layouts) |
| A mark or state the component does not draw (an asterisk the story adds) | a component suggestion, with file and line |
| The opposite of what the headless library does by default | a component suggestion; the current behavior keeps its story |
| An arrangement one screen uses, a whole screen, a real case of the product (product data, domain rules) | the story of the pattern or page that owns it. A recipe built only from the component's props and other kit components (a schema's messages passed through `errors`) is a Layouts story of the component. |
| A side-by-side `All` story | none of your own; one the file already has, under any name (`All`, `Variants`, `Sizes`), is kept as `All`, as architecture.md § Tags says |

## 5. The name

| Group | Name it | Examples | Never |
| --- | --- | --- | --- |
| Default | `Default` | | `Primary`, `Basic`, `Playground` |
| Layouts | where things go, as a noun phrase | `IconBeforeLabel`, `StackedFields`, `PanelOnRight`, `WithoutFooter` | a purpose (`LaunchChecklist`), a prop value (`ScrollFadeOff`), a state |
| Variants | the value; part then value for a part | `Secondary`, `FooterOutline` | the component (`ButtonSecondary`) |
| Sizes | the value | `Small`, `Large` | |
| States | the condition; part then state for a part | `Disabled`, `Open`, `Hover`, `DisabledOption` | the prop (`DefaultOpen`, `IsDisabled`) |
| Behaviors | what happens, as a present-tense sentence that matches the proof | `ClosesOnEscape`, `DisabledIsSkippedByTab` | a bare state, a prop (`Controlled`), a step (`ClickTest`) |

- Never, in any group: the component's name, a number as a counter
  (`Example2`), `Test`, `Demo`. A size whose value is a number is `Size`
  and the value (`Size16`).
- A value whose name is a JavaScript global (`Error`, `Map`, `Set`) is the
  value followed by the prop's word (`ErrorVariant`), since a linter
  rejects shadowing it.
- The text a component wraps is its `Label` part: an icon with no text is
  `WithoutLabel`. A component with a size for the icon-only case
  (`size="icon"`) shows it in Sizes instead.

## 6. The plan

One row per item, before any file is written or moved.

| Item | Group | Story | File |
| --- | --- | --- | --- |
| `variant="destructive"` | Variants | `Destructive` | `variants.stories.tsx` |
| disabled | States | `Disabled` | `states.stories.tsx` |
| a disabled button is skipped by Tab | Behaviors | `DisabledIsSkippedByTab` | `behaviors.stories.tsx` |
| hover look, no pseudo-states addon | — | not delivered: needs the addon | — |
| `asChild` | — | no story: a control of `Default` | — |
