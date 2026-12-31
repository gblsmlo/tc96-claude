---
description: "How one story is written: what differs from Default, the render, args, controls, accessibility, descriptions."
---

# Story rules: how one story is written

The rules a story of any group follows. The file around it is
architecture.md; its group and name are decision-matrix.md; a `play` is
plays.md; the syntax is csf.md.

## What makes the story differ from Default

| The story is | It differs by |
| --- | --- |
| a variant, a size, a state a prop sets | its `args` |
| a hover, focus-visible or active look | `parameters: { pseudo: { hover: true } }` (`focusVisible`, `active`); a selector in place of `true` forces it on one part |
| a composition | the body, written in the story: in `args.children`, or in an inline `render` when it needs state |
| a layout | its `args`, or `globals: { viewport: … }` when it depends on a breakpoint |
| a state set on a wrapper part, or reachable only through `render`/`as` | an inline `render` |
| a behavior | its `play`; it renders what `Default`, a layout or a state renders |

## Args

| Rule | Detail |
| --- | --- |
| Three levels | What the project shares goes on the preview, what the file shares on the meta, what one story changes on the story. |
| Nothing repeated | A story repeats no meta arg. A file repeats nothing the preview sets (an arg, a parameter, a decorator), except the `autodocs` tag. |
| No default written | No level writes an arg equal to the component's default (`size: 'default'`). |
| Values come from the component | Read them in its types. A list of values is typed against the prop: `satisfies ReadonlyArray<NonNullable<ToggleProps['size']>>`. |
| Each prop by its name | The meta names every arg it passes, so the reader sees what the component needs. Long data comes from the fixtures as the value of one prop (`entries`); never one object spread that hides the props (`...feedArgs`). |
| The real prop or attribute | `disabled`, `aria-invalid`. Never a class or a style written in the story to fake a state or a look. |
| No story-only arg | In a story a reader sees, an arg is a prop of the component: the reader would look for `showFooter` in the package. A part's look is written on the part, in the `render`. Behaviors and Measures may have one (a harness callback), typed on the meta, never cast: csf.md § An arg the component does not take. |
| `argTypes` is the exception | Only to correct what the types cannot say: a `string` that takes a closed set, a callback to hide, a value that cannot be serialized (`mapping` from a name to the value). |
| The environment is not an arg | Theme, router, session, data client and locale come from a decorator: the preview for the project, the meta for a file, the story for one case. |

## Content

- Neutral and in one domain for the whole component ("Save", "Project
  name"). Never placeholder text.
- No real service: no network, clock or storage. Data comes through
  `args` or the project's mock; an image is a `data:` URI; a date is
  mocked in `beforeEach`.
- A story built from another extends it in the same file and never
  changes the other's args. Across files, the sample data is shared through
  the fixtures and the markup is written again.

## The render

- It is inline and shows the whole composition: the component, its parts and
  the state the caller keeps. Never one component imported from a helper
  file: architecture.md § Where the render lives.
- It exists only when `args` cannot say it: parts to compose, or state. A
  story whose difference is a prop has only `args`, over the `render` of the
  meta when the file has one.
- What the user changes on the story stays changed: a controlled component
  keeps its state in the `render`, and the callback of the args is still
  called.
- A callback the `render` wraps is taken out of the args, so the shown code
  has no `args.onValueChange?.()` (csf.md § A story with a render).

## Controls

- `parameters.controls.include` lists the props whose change is seen on the
  story: a look, a size, a state, a short text. Needed only when the types
  offer more than that. Data, nodes, callbacks and the state the `render`
  keeps stay out: Storybook draws a JSON editor for them, which breaks the
  story. The docs table still lists every prop.
- A story whose `render` takes no args sets
  `parameters: { controls: { disable: true } }`: a control that changes
  nothing misleads.

## Default

- It sets no arg of its own: its args are the meta's.
- A form control that needs its label to pass the accessibility check gets
  a meta `render` that writes the `<label>` beside it; every story of the
  file renders through it.
- A component that shows nothing alone (a separator) gets a meta `render`
  that places it between content; every story of the file then renders
  through it. A width it needs goes in that `render`, not in a decorator.
- A `Default` that renders an open overlay sets
  `parameters.docs.story.inline: false` and `parameters.docs.story.height`,
  since an inline overlay covers the docs page.

## Things that open

A Layouts, Variants, Sizes or States story whose difference is inside
something that opens (a dialog, popover, sheet, menu, select) renders it
open through its prop (`defaultOpen`), so the reader sees it without
clicking. A story whose difference shows while closed (the size of a
select's trigger) stays closed.

## Descriptions

| Group | JSDoc above the export |
| --- | --- |
| Compositions, Layouts, Variants | one line: when to choose it (`/** For an action that deletes or cannot be undone. */`) |
| States | one line: what the user can still do in that state |
| Default, Sizes, Behaviors, Measures | none |

`parameters.docs.description.story` is only for a story with no export of
its own to comment. A prop is described in the component's doc comment,
never again in `argTypes`.

## Accessibility

Every story, `Default` included, passes the accessibility check as an
error. Fix the story first:

| The story has | It needs |
| --- | --- |
| an icon-only button | `aria-label` |
| a form control | a visible `<label htmlFor>` with a matching `id`; `aria-label` where the design has no visible label. A placeholder is not a name. |
| several instances | an `id` and a name each |
| an invalid state | `aria-invalid="true"`, the error text linked by `aria-describedby`, and text or an icon, not color alone |
| a heading or wrapper it adds | no violation, and no second `main` |

Never lower the accessibility level, add an exception or remove a failing
story to pass. An exception is the project owner's decision: stop and ask.
A contrast failure is fixed in the component or the theme, never in the
story.

## The component is not changed

A bug (Escape does not close), an accessibility gap (an active item with
no `aria-current`) or an API problem (a prop whose values answer two
questions) found while writing is a component suggestion, with file and
line. Stories are written for the component as it is. A file left with a
story that fails for such a reason gets the `needs-work` tag
(architecture.md § Tags).
