---
description: "How one story is written: what differs from Default, args, accessibility, descriptions."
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
| a layout | a fixtures composition, or `globals: { viewport: … }` when it depends on a breakpoint |
| a state set on a wrapper part, or reachable only through `render`/`as` | an inline `render` |
| a behavior | its `play`; it renders what `Default`, a layout or a state renders |

## Args

| Rule | Detail |
| --- | --- |
| Three levels | What the project shares goes on the preview, what the file shares on the meta, what one story changes on the story. |
| Nothing repeated | A story repeats no meta arg. A file repeats nothing the preview sets (an arg, a parameter, a decorator), except the `autodocs` tag. |
| No default written | No level writes an arg equal to the component's default (`size: 'default'`). |
| Values come from the component | Read them in its types. A list in the fixtures is typed against the prop: `satisfies ReadonlyArray<NonNullable<ToggleProps['size']>>`. |
| The real prop or attribute | `disabled`, `aria-invalid`. Never a class or a style written in the story to fake a state or a look. |
| A story-only arg is typed | An arg the component does not take (a part's look, a harness callback) is typed on the meta, never cast: csf.md § An arg the component does not take. |
| `argTypes` is the exception | Only to correct what the types cannot say: a `string` that takes a closed set, a callback to hide, a value that cannot be serialized (`mapping` from a name to the value). |
| The environment is not an arg | Theme, router, session, data client and locale come from a decorator: the preview for the project, the meta for a file, the story for one case. |

## Content

- Neutral and in one domain for the whole component ("Save", "Project
  name"). Never placeholder text.
- No real service: no network, clock or storage. Data comes through
  `args` or the project's mock; an image is a `data:` URI; a date is
  mocked in `beforeEach`.
- A `render` is inline and calls a fixtures composition, passing the
  args: `render: (args) => <ComposedSidebar {...args} />`.
- A story built from another extends it in the same file and never
  changes the other's args. Across files, share through the fixtures.

## Default

- It sets no arg of its own: its args are the meta's.
- A form control that needs its label to pass the accessibility check gets
  a meta `render` that calls a fixtures composition with the label
  (`LabeledInput`); every story of the file renders through it.
- A component that shows nothing alone (a separator) gets a meta `render`
  that calls a fixtures composition placing it between content; every
  story of the file then renders through it. A width it needs goes in
  that composition, not in a decorator.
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
