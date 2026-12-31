---
description: What gets stories, the folder, files, titles, tags and sidebar of a component's stories, and what the fixtures and the harness hold.
---

# Architecture: where stories live

What gets stories, the folder, the files, the titles, the tags and the
sidebar. Which group a story belongs to is decision-matrix.md.

## What gets stories

| Unit | Stories |
| --- | --- |
| A UI kit component (a UI package, or the app's UI folder) | yes |
| A shared component that knows no feature | yes, when it takes prepared props |
| A component a feature exports from its `index.ts` | yes, when it takes prepared props |
| A component that fetches | as network-mocks.md § Decide first says |
| A page, a route, a loader, a server function, a whole screen | no: stop and say so |

## One folder per component

```text
<stories root>/<layer>/<component>/
  <component>.stories.tsx   <Layer>/<Component>             Default; the docs page
  compositions.stories.tsx  <Layer>/<Component>/Compositions
  layouts.stories.tsx       <Layer>/<Component>/Layouts
  variants.stories.tsx      <Layer>/<Component>/Variants
  sizes.stories.tsx         <Layer>/<Component>/Sizes
  states.stories.tsx        <Layer>/<Component>/States
  behaviors.stories.tsx     <Layer>/<Component>/Behaviors
  measures.stories.tsx      <Layer>/<Component>/Measures  tests only, not in the sidebar
  <component>-fixtures.ts   sample data (.tsx when it holds JSX)
  <component>-harness.tsx   components only Behaviors and Measures render
```

- The root file holds `Default` and nothing else. A group file exists only
  when its group has a story.
- The two helper files exist only when they have something to hold.
- Paths are kebab case (`ui/date-picker/date-picker.stories.tsx`).
- The folder holds these files only. A helper another folder imports stays
  where it is.
- Data another component's folder needs (the people of `avatar-fixtures`)
  is imported from the folder that owns it, never copied.

| The project keeps stories… | The component's folder is |
| --- | --- |
| in a stories tree | `<stories root>/<layer>/<component>/`. `<stories root>` is the folder under a `stories` glob that already holds story files. |
| beside the component's source | the component's own folder. A component in a flat folder of many gets a new `<component>/` folder there. |
| nowhere yet | `<stories root>/<layer>/<component>/`. `<stories root>` is the shallowest existing folder the first `stories` glob matches: `src/` for `../src/**/*.stories.tsx`; for a glob with a wildcard folder (`packages/*/src/**`), that folder in the component's package, never the part before the wildcard. |

## Titles and ids

- Every meta writes its `title`, static and unique in the project:
  `<Layer>/<Component>` on the root file, `<Layer>/<Component>/<Group>` on
  a group file (`UI/Button/Variants`). A title Storybook infers from the
  path has no group segment.
- `<Layer>`, first match:
  1. the layer the titles of neighbour components use;
  2. for a component a feature exports, `Features/<Feature>`;
  3. the folder under the package's `src/` that holds the component's
     folder, in PascalCase, two letters or fewer upper-cased (`ui` → `UI`);
     the package name without its scope when the component's folder sits
     directly in `src/`. A derived layer is project note 12.
- Story id: the title and the export name, each in kebab case, joined by
  `--` (`UI/Button/Behaviors` + `ClosesOnEscape` →
  `ui-button-behaviors--closes-on-escape`). Links, tests and the manifest
  use it, so a changed title or export name changes it.
- Test name: the export name start-cased (`ClosesOnEscape` →
  `Closes On Escape`).

## What each file sets

| | Root file | Group file |
| --- | --- | --- |
| `title` | `<Layer>/<Component>` | `<Layer>/<Component>/<Group>` |
| `component` | the component | the component |
| `subcomponents` | its parts | — |
| `tags` | `['autodocs']` | `['!autodocs']` |
| `args` | each prop by its name, callbacks as `fn()` | the same args and callbacks |
| Stories | `Default` only | the stories of the group |

The syntax is csf.md.

## Where the render lives

The story file holds the render: the component, every part it composes, the
state the caller keeps, and any small component the composition needs. The
person who installs the component and the agent that reads the story copy that
code, and `./<component>-fixtures` does not exist in their project: a story
that renders `<ComposedSidebar />` from it teaches nothing.

| File | It holds | It never holds |
| --- | --- | --- |
| a story file | the `render`, and the small components it uses, above the story | an import from the harness, except in Behaviors and Measures |
| `<component>-fixtures` | sample data, option lists, plain functions over them, mock handlers, the `include` list of the controls, a decorator that only sizes the canvas (`AlertCanvas`) | a component that renders the component, its parts or another UI component; a `render` function; an args object the metas spread; a call to `fn()`; a decorator that repeats the preview |
| `<component>-harness` | a component only a `play` or a measure needs: a button that moves the component through its props, a select inside a form | anything a Default, Compositions, Layouts, Variants, Sizes or States story renders |

- An icon or a short node inside sample data is data. A component that places
  parts is not, whatever its file is called.
- Compositions repeat the code they need: each one is read alone. What
  repeats is moved to the fixtures only when it is data.
- A `fixtures/` folder follows the row of `<component>-fixtures`.

Why, on the tooling side: the manifest builds each story's code example from
the story file, and drops an imported args object that holds a call and an
imported `render` function.

## Tags

| Tag | Set where | Means |
| --- | --- | --- |
| `autodocs` | the root file, always | the docs page lives here |
| `!autodocs` | every group file, always | its stories are off the docs page |
| `!dev` | the meta of the measures file only; never on a group file, a story or the preview | the story shows nowhere and still runs as a test |
| `!test`, `!manifest` | a side-by-side `All` story, which comes first in its file | out of the tests and out of the manifest |
| `!manifest` | the meta of the measures file too | an agent never copies a test as an example |
| `needs-work` | the meta of a file left with a failing story | named in the report; not a state to merge |
| any other project tag | only when `main.*` declares it | an undeclared one is removed and reported |

## The measures file

`measures.stories.tsx` holds the checks that need a real browser and no user
event: a long text is cut before the value beside it, a part stays inside its
box, a size or a position the component sets on purpose. A reader of the
sidebar learns nothing from them, so its meta sets
`['!autodocs', '!dev', '!manifest']`.

- One story per thing that breaks alone, with a `play` that measures, named by
  what holds (`LongLabelIsCutBeforeItsValue`).
- A check that needs a user event first is a Behaviors story.
- A role, a name, a part present or absent needs no browser: it is a contract
  test (decision-matrix.md § 4), never a measure.

## A second component, or a part

A component exported beside the main one gets its own folder and title
next to it (`UI/AvatarGroup` in `avatar-group/`, never
`UI/Avatar/AvatarGroup`) when all four hold, each read in the source:

1. the package exports it from a public entry: its own `exports` key, or a
   file a wildcard key maps to that has a named export of it;
2. it has a props type of its own, named or inline;
3. it renders with no other component of the package around it: it reads
   no context a root, provider or parent part creates;
4. it is not one of these: an export of the same pattern's source folder (a
   pattern has one title, unless it is a family: below), or a component that
   returns the main one filled from other input, such as a schema (it is the
   main one, called another way).

A pattern is a **family** when no export bears its name (`Widgets` exports no
`Widgets`) and two or more pass 1 to 3. Each of those gets
`<Layer>/<Pattern>/<Component>`, with the source's subfolder between them when
it groups by one (`Patterns/Widgets/Finance/BudgetWidget`). Its own parts
(`TransactionListItem`) stay in `subcomponents`. Each file is loaded on its own
by the test runner, so a family costs by files, not by stories: one pattern
went from 46 s in 5 files to 252 s in 52 (tc96-ui #1007, one worker). Prove
what the members share once, in the part that does it, and run one member's
folder while editing.

Anything else (`AvatarImage`, `DialogFooter`) is a part: it goes in
`subcomponents` of the root meta of the component it is placed in (the
`AvatarGroupCount` of a group goes with `AvatarGroup`, not `Avatar`). Its looks
are stories of the root; its states only for the roles of decision-matrix.md
§ 8.

## Sidebar order

The groups appear in this order under each component: `Compositions`,
`Layouts`, `Variants`, `Sizes`, `States`, `Behaviors`. The order is set once in the
configuration, never in a story file. A project with no comparator adds
this one to `main.*`:

```ts
const storyGroups = [
  'Compositions',
  'Layouts',
  'Variants',
  'Sizes',
  'States',
  'Behaviors',
]

const byStoryGroup = (a: { title: string }, b: { title: string }) => {
  const partsA = a.title.split('/')
  const partsB = b.title.split('/')
  const length = Math.max(partsA.length, partsB.length)
  for (let index = 0; index < length; index += 1) {
    const segmentA = partsA[index]
    const segmentB = partsB[index]
    if (segmentA === segmentB) continue
    if (segmentA === undefined) return -1
    if (segmentB === undefined) return 1
    const groupA = storyGroups.indexOf(segmentA)
    const groupB = storyGroups.indexOf(segmentB)
    if (groupA !== -1 && groupB !== -1) return groupA - groupB
    if (groupA !== -1) return 1
    if (groupB !== -1) return -1
    return segmentA.localeCompare(segmentB)
  }
  return 0
}

// in the main configuration
storySorts: [byStoryGroup],
```

A project that already has a comparator changes its list of group names
to these six; it does not add a second one. Where the installed
Storybook has no `storySorts` (search `node_modules/storybook/dist`), the
comparator goes in `parameters.options.storySort` of the preview.

## The manifest

- Each story file is one manifest entry: the root (`ui-button`) and one
  per group file (`ui-button-variants`). Each repeats the props; the
  examples of a group are in its entry.
- An agent reads the first three stories of a file in full and a summary
  of the rest, so `Default` comes first.
- A group file is never tagged `!manifest`; the measures file always is.
