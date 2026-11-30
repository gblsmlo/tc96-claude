---
name: sb-plan
description: Use when something needs a Storybook coverage plan before any story is written — "plan the stories for this component", "what stories does Button need", "which Storybook level does this belong to", "what should the title be", "story or control", "how many stories for this state", "name these stories". Reads the source of the primitive, pattern, block or template, picks the sidebar level, decides which states and props become a story and which become a control, names everything, and replies with a coverage plan as a table. It creates and edits no file. Not for writing the story files (sb-write), play functions, visual comparison or network mocks (sb-test), or accessibility guarantees (sb-a11y).
tags:
  - skill
  - storybook
---

# sb-plan

Decide what will exist in Storybook for one thing, before any file is written.

The output is a coverage plan in the reply. It is a table, not a file. This skill never creates or edits a story file.

## Steps

1. **Read the source.** Open the file of the thing being planned. List:
   - its props;
   - each variant prop and all its values;
   - each state it can be in (disabled, loading, invalid, read-only, open, selected...) and how the state is set: a prop, an HTML attribute, or a user interaction;
   - props that change the structure, such as a prop that swaps the rendered element;
   - whether it fetches data.
2. **Find the stories.** Find the `.storybook` folder. In a monorepo it is often inside an app, for example `apps/storybook/.storybook`. Read the `stories` globs in its `main.*` file. Search them for stories that already exist for this thing. Then read "When stories already exist" below.
3. **Pick the sidebar level.** Use the table below.
4. **Apply "story or control"** to every state and every prop.
5. **Name everything.** Title, file, story names.
6. **Write the plan.** Use the template at the end. Mark what does not apply and why. Ask a question only when the level is unclear. Every other doubt has a rule below.

## Sidebar levels

The top level of the sidebar has six entries, in this order. They go from the abstract to the concrete. Each one may use only the ones before it.

```text
Introduction/            installation, how to use, conventions
Foundations/             tokens: color, typography, spacing, radius, shadow, motion, grid
Primitives/              Button, Input, Box, Stack, Slot, Grid, Container
Patterns/
  Page/                  WithSidebar, WithoutSidebar
  <other patterns>/
Blocks/                  parts of a page with realistic content, to copy
Templates/               whole pages, built on Patterns/Page
```

| Order | Level | What goes in it | May use | Title example | Minimum coverage |
| --- | --- | --- | --- | --- | --- |
| 1 | Introduction | Text: installation, how to use, conventions | Nothing | `Introduction/Getting Started` | Pages of text (MDX). No stories. |
| 2 | Foundations | Tokens: color, typography, spacing, radius, shadow, motion, grid | Nothing | `Foundations/Grid` | One MDX page per token group. It shows every token with its name and value. No stories, no `Playground`. |
| 3 | Primitives | One single piece, built on the headless base library or made for layout, with no product domain: `Button`, `Input`, `Box`, `Stack`, `Slot`, `Grid`, `Container` | Foundations | `Primitives/Button` | `Playground`. One story per variant prop (`Variants`, `Sizes`). `States`. `Loading`, `Error`, `Empty` when the component has that state. `LongText` when it shows text the consumer supplies. |
| 4 | Patterns | Joins two or more primitives, is **imported as a component** (it has an API and props) and serves more than one case. The page shells live in the group `Patterns/Page` | Primitives | `Patterns/FormField`, `Patterns/Page/WithSidebar` | `Playground`. One story per structural configuration (for a page shell: sidebar on the left, sidebar collapsed). `Loading`, `Error`, `Empty` when it shows data. One interaction for its main flow. |
| 5 | Blocks | A part of a page with realistic content, **copied and adapted**, not imported | Primitives, Patterns | `Blocks/LoginForm` | One story per variation, `Default` first, with its code shown so it can be copied. A loading, error or empty state is a variation when the block has it. When it fetches, the network is mocked in every story. An interaction for its main action. |
| 6 | Templates | A whole page, ready to copy, built on a shell from `Patterns/Page` | All the previous ones | `Templates/ProjectsList` | One story per page: `Default`, with realistic content. The network is always mocked, never the real backend. The main user journey as an interaction. |

Primitives and Patterns are documented the same way: one title, one story file, the generated docs page. The page shells are components like any other Pattern: `Patterns/Page/WithSidebar` is one title, and its formations are stories of that file.

The dependency rule is part of the level. A Pattern that needs a Block is in the wrong level, or the Block is. Say so in the plan under "Open questions".

The sidebar order has one source, the `storySort` of the project configuration. This is the target:

```ts
// .storybook/preview.ts
parameters: {
  options: {
    storySort: {
      order: ['Introduction', 'Foundations', 'Primitives', 'Patterns', 'Blocks', 'Templates'],
    },
  },
},
```

Confirm the option in the installed Storybook version. This skill does not edit the config. When the project's order differs, write it under "Project changes needed".

### Which level?

Ask these questions in this order. Stop at the first "yes".

| Question | Level |
| --- | --- |
| Is it only text: installation, usage, conventions? | Introduction |
| Is it a token, not a component? | Foundations |
| Is it one single piece with no product domain? It may be built on a headless library, it may be a layout piece, and it may use a small primitive inside, such as a spinner. | Primitives |
| Does it join two or more primitives, is it imported as a component with its own props, and does it serve more than one case? | Patterns |
| Is it a part of a page with realistic content, meant to be copied and adapted? | Blocks |
| Is it a whole page, ready to copy? | Templates |

A story sits under the level of what it renders. A `LoginForm` rendered inside a page belongs to `Blocks/LoginForm`, not to the page.

Two tests settle most doubts between Patterns and Blocks:

- **Imported or copied?** A Pattern is imported and configured by props. A Block is copied into the product and edited there.
- **One case or several?** A Pattern serves more than one case. A piece that serves one case with fixed content is a Block.

If two answers still fit, ask one question. Example: "`PriceTag` formats a number and has no product domain. Should it be a Primitive or a Pattern?"

## When stories already exist

The structure in this skill is the target. A project may have older stories in another shape: another top level (`UI/Button`), one component split over several titles or files (`Button/Behavior`, `Button/Usages`), or one story per value (`SizeSm`, `SizeLg`).

- Do not ask which convention to follow. Plan the whole component in this structure.
- Do not keep an older story because it exists. The plan lists the stories the component needs. An older story that matches one of them is that row.
- List the older files under "Replaces". Say what each one held in a few words.
- An older story that proves behavior with an interaction is not lost: name the behavior under "Handed to other skills".
- An older story that only shows the component inside example content (a usage demo, a composition with other components) is not carried over. The same goes for a hand-made docs page. Say so under "Replaces".
- Helper files used only by the older stories go with them. List them in the same line.
- If the project needs a change outside the story file for the new title to work (for example a sidebar order list that does not know `Primitives`), write it under "Project changes needed". Do not make the change.

Existing stories that already follow this structure are kept. The plan then lists only what is missing or wrong.

## Starting point for every component

Three things, in this order:

1. `Playground`.
2. The variants.
3. The states `Loading`, `Error`, `Empty`.

`Playground` is always the first story. It is the component with its default args and every useful prop as a control.

A state the component does not have goes in the plan as "does not apply", with the reason. Button has no `Empty`: it shows no data. Never invent a state the component cannot be in.

At Blocks and Templates there is no `Playground`: they are copied, not configured by props. The first story is `Default`.

## Story or control

The central rule: **a state that only changes the appearance is a control, not its own story.**

- It becomes a control in `Playground` when a prop or attribute sets it (`disabled`, `aria-invalid`, `readOnly`, `variant`, `size`).
- All appearance-only states of one component are shown together in ONE story named `States`. They sit side by side and each instance is labelled. An Input with default, error, active (focused) and hover gets a single `States` view, not four stories. Each of them enters only if the component styles it.
- States that exist only through interaction (hover, focus, pressed) cannot be set by a prop. The plan lists them in the `States` row as "interactive". It marks them as needing proof by interaction. That proof is the job of sb-test.
- Each variant prop gets ONE story that shows all its values side by side: `Variants` for `variant`, `Sizes` for `size`. Not one story per value. The values are also controls in `Playground`.

A **variant prop** is a prop with a fixed list of values where each value gives a different look: `variant`, `size`, `tone`. An HTML attribute counts when the component styles some of its values. An Input that has its own classes for `type="search"` and `type="file"` gets a `Types` story with the values it styles, plus the plain one. When the type is open (`size` also accepts any number), show the fixed values. Add one open value only if it looks different.

A component that fills the whole page (a page shell, a Template) cannot be shown side by side: each instance brings its own `main` landmark. Give it one story per value instead (`FullWidth`, `SidebarOnRight`).

A **state** goes in `States` only when the component styles it. Look for it in the source: a class, an attribute selector, a `data-*` attribute. "Filled" or "placeholder shown" is not a state unless the source styles it. A boolean prop that only changes the look (`unstyled`) is a control and a row in `States`.

A state the browser sets by itself (autofill) is listed with the interactive ones.

A prop that changes behavior but not what is seen is a control only. It gets no story, even when it swaps the element underneath. A prop that swaps the rendered element gets a story only when the result looks or acts differently for the user: a Button rendered as a link navigates, so `AsLink` is a story; a layout box rendered as a `ul` looks the same, so it is a control. Name the behavior under "Handed to other skills".

**Playground controls** are the props that change what is seen: the variant props, the state props the component styles, and the text props (`children`, `placeholder`). A prop that changes only behavior may be a control too. Callbacks and props that take an element are not controls. A prop that only sets the first value (`defaultOpen`) is not a control either: changing it after the first render does nothing. Give that value a story.

A state becomes its own story only when at least one of these is true:

- **(a)** The content or structure changes, not just the look. Loading shows a spinner and hides the label. Empty shows a message instead of a list. A prop renders the component as a link.
- **(b)** It needs different data or a different mocked response.
- **(c)** It is a hard case worth pinning: very long text, a narrow container.

Error follows the same test. It gets its own `ErrorState` story when the component renders something for it (a message, a retry button). When error only changes the border color (an Input with `aria-invalid`), it is a row in `States`.

| Case | Decision |
| --- | --- |
| Button `disabled` | Control in `Playground`, and a row in `States` |
| Button `loading` | Own story `Loading` (spinner shown, label hidden) |
| Button `variant` | Control in `Playground`, and one `Variants` story |
| Button rendered as a link | Own story `AsLink` (the structure changes) |
| Input `type="search"` and `type="file"`, styled by the component | One `Types` story |
| A prop that changes behavior and not the look | Control only, no story |
| Input invalid (`aria-invalid`) | Row in `States`. Only the border changes. |
| Input focus | Row in `States`, marked interactive |
| List with no items | Own story `Empty` (a message replaces the list) |
| Paragraph of 400 characters in a Button | Own story `LongText` (hard case) |

## Naming

**Title.** `<Level>/<ComponentName>`. The component name is PascalCase, as exported: `Primitives/Button`. A third segment only groups a family: `Patterns/Page/WithSidebar`, `Blocks/Billing/PricingTable`. One title per component. No per-page sub-titles such as `Button/Behavior`.

**File.** One story file per component, named after the component in kebab-case: `button.stories.tsx`. It goes in a folder that mirrors the title, under the folder the `stories` glob reads. With the glob `../src/**/*.stories.tsx` in `apps/storybook/.storybook/main.ts`, the Button file is `apps/storybook/src/primitives/button/button.stories.tsx`. Write the full path from the repository root in the plan.

**Story names.** PascalCase. They name the state or the prop, never the demo.

| Name | Use |
| --- | --- |
| `Playground` | First story of Primitives and Patterns |
| `Variants` | All values of the `variant` prop |
| `Sizes` | All values of the `size` prop |
| `States` | All appearance-only states |
| `Loading` | Loading state |
| `ErrorState` (shown as "Error") | Error state |
| `Empty` | Empty state |
| `Default` | Only at Blocks and Templates |

The error story is exported as `ErrorState` and shown as "Error". A module-level binding called `Error` shadows the JavaScript global, and linters reject it. In the plan, write it as `ErrorState (shown as "Error")`.

More names:

- Another variant prop: the plural of the prop. `tone` gives `Tones`, `type` gives `Types`. When the plural reads badly, use the noun: `align` gives `Alignments`, `justify` gives `Justifications`.
- `LongText`: when the component shows text the consumer supplies (a label, a value) that can be longer than its box.
- A structural story: what the component becomes. `AsLink`, `WithIcon`, `Collapsed`.
- A story that exists only to prove behavior: what is guaranteed, verb first. `SubmitsOnEnter`, `BlocksClickWhileLoading`.

Never use:

- the component name inside the story name (`ButtonPrimary`);
- numbers (`Example2`);
- `Test`, `Demo`, `Basic`;
- a name that describes the layout of the demo (`ThreeColumns`, `SideBySide`).

## The plan

The plan has these parts, in this order:

1. A header: title, level, story file path, source file.
2. A table of stories, in the order they will appear. Columns: Story, Shows, How it is set (args / render / mocked data), Why it is a story.
3. The Playground controls.
4. "Does not apply": one line per state, value or prop left out, with the reason.
5. "Replaces": older story files this plan takes the place of. "none" when there are none.
6. "Project changes needed": changes outside the story file. "none" when there are none.
7. "Handed to other skills": one line per need. Say what must be proven or guaranteed, not how.
8. "Open questions": only what the person must decide. "none" when there are none.

### Template

```markdown
## Plan: <Name>

- Title: `<Level>/<Name>`
- Level: <level> (<why>)
- Story file: `<full path>/<name>.stories.tsx`
- Source: `<path to the source file>`

| Story | Shows | How it is set | Why it is a story |
| --- | --- | --- | --- |

**Playground controls:** <props>

**Does not apply**
- `<State>`: <reason>

**Replaces**
- `<older file>`: <what it held>

**Project changes needed**
- <change, or "none">

**Handed to other skills**
- sb-test: <behavior to prove>
- sb-a11y: <what needs an accessible name or keyboard proof>

**Open questions**
- <one question, or "none">
```

### Worked example: a Tag

`Tag` is an example component. Facts read from its source, `packages/ui/src/components/tag.tsx`: props `tone` (neutral, info, success, danger), `size` (sm, md), `disabled`, `onRemove` (when set, the tag renders a remove button), `children`. The source styles `disabled`, hover and focus. It fetches nothing. The project has older stories in `apps/storybook/src/ui/tag/`, one per tone, under the title `UI/Tag`.

```markdown
## Plan: Tag

- Title: `Primitives/Tag`
- Level: Primitives (one base component, no data, no product meaning)
- Story file: `apps/storybook/src/primitives/tag/tag.stories.tsx`
- Source: `packages/ui/src/components/tag.tsx`

| Story | Shows | How it is set | Why it is a story |
| --- | --- | --- | --- |
| `Playground` | Tag with default args | `children` | First story. Every useful prop is a control. |
| `Tones` | neutral, info, success, danger side by side, labelled | `tone` per instance | One story for the whole prop |
| `Sizes` | sm and md side by side, labelled | `size` per instance | One story for the whole prop |
| `States` | default and disabled from props; hover and focus marked interactive | `disabled` per instance | All appearance-only states in one view |
| `Removable` | Tag with its remove button | `onRemove` | The structure changes |
| `LongText` | A label longer than its container | long `children`, narrow container | Hard case worth pinning |

**Playground controls:** `tone`, `size`, `disabled`, `children`

**Does not apply**
- `Variants`: Tag has no `variant` prop. Its look prop is `tone`.
- `Loading`: Tag has no loading state.
- `ErrorState (shown as "Error")`: Tag renders nothing for an error.
- `Empty`: Tag shows no data.

**Replaces**
- `apps/storybook/src/ui/tag/tag.stories.tsx`: title `UI/Tag`, one story per tone (`Neutral`, `Info`, `Success`, `Danger`). `Tones` covers them.

**Project changes needed**
- The sidebar order in `apps/storybook/.storybook/preview.ts` lists `UI` and not `Primitives`.

**Handed to other skills**
- sb-test: hover and focus change the look; the remove button calls `onRemove`; a disabled Tag does not call it.
- sb-a11y: the remove button needs an accessible name.

**Open questions**
- none
```

## Not this skill

- Writing the story files: sb-write.
- Play functions, visual comparison, network mocks: sb-test.
- Accessibility guarantees: sb-a11y.

This skill ends when the plan is in the reply.
