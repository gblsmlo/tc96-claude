# The expected file structure

Where the files of the six pages go. The trees are the real folders of `tc96-parttens` on `main`; read them there before laying out a new node: `apps/storybook/src/ui/alert/`, `patterns/records/dialog/`, `patterns/properties/`, `patterns/collection/`, `patterns/widgets/`. What each page holds is in `paginas-do-componente.md`; this file says where it lives.

Every folder below is a **node**: a `<Layer>/<Component>` of the sidebar, with its own `api-reference.mdx`.

---

## 1. A component on the six pages

`apps/storybook/src/ui/alert/`. A second example with the same shape: `ui/pagination/` (no `-frame`, since its parts need no canvas).

```text
ui/alert/
  api-reference.mdx           the API Reference page (MDX), attached to the hidden CSF below
  api-reference.stories.tsx   hidden CSF ('!autodocs', '!dev'); holds Anatomy
  playground.stories.tsx      one story, Playground; texts, look and state props, parts as controls
  stories.stories.tsx         one story per non-default value of a look or state prop; no play
  behavior.stories.tsx        one play per guarantee
  usages.stories.tsx          real content in context; a light play
  layouts.stories.tsx         one story per structure; no args, no controls, no play
  alert-controls.ts           the controls interface, the Playground args and argTypes
  alert-variants.ts           value lists of the look props (variant names, status icons)
  alert-layouts.tsx           ComposedAlert and every composition more than one page renders
  alert-frame.tsx             the width decorator (named -canvas when -frame would read as a part)
```

| File | Needed when |
| --- | --- |
| the six page files | always; `layouts.stories.tsx` only when the component has parts to combine or an element swap |
| `-controls.ts` | always: the Playground and Stories share it |
| `-layouts.tsx` | a composition is rendered by more than one page |
| `-variants.ts` | a look prop has a list of values the controls and the Stories both need |
| `-data.ts` | sample data (people, options, tags) that more than one page reads |
| `-frame.tsx` / `-canvas.tsx` | the component needs a width or padding to be readable |

A support file exists only when it has something to hold. Do not create an empty one to match a tree.

---

## 2. A node with two root components

`apps/storybook/src/patterns/records/dialog/`: `RecordDialog` and `RecordConfirmDialog` share one node. The first one owns the six page files; the second one's Stories and Behavior live in **companion files with the same title**, in a folder named after the page.

```text
records/dialog/
  api-reference.mdx            documents both components, one section per part
  api-reference.stories.tsx    hidden CSF; holds the Anatomy of each
  playground.stories.tsx
  stories.stories.tsx          title …/Dialog/Stories
  stories/
    confirm.stories.tsx        title …/Dialog/Stories (same title; the second component's values)
  behavior.stories.tsx         title …/Dialog/Behavior
  behavior/
    confirm.stories.tsx        title …/Dialog/Behavior (same title)
  usages.stories.tsx           title …/Dialog/Usages
  usages/
    calendar.stories.tsx       title …/Dialog/Usages (same title); one screen per file
    inline-properties.stories.tsx
    row-properties.stories.tsx
    simple-form.stories.tsx
  layouts.stories.tsx
  record-dialog-controls.ts    controls of both components
  record-dialog-layouts.tsx    the compositions
  create-contact-dialog.tsx    fixtures other folders import by path (collection/usages)
  create-event-dialog.tsx
  lead-dialog.tsx  note-dialog.tsx  creatable-property.tsx
  event-record.ts  lead-record.ts  note-record.ts  project-record.ts
```

Use `usages/` when one `usages.stories.tsx` would be too large: each screen keeps its own file and its named `render`, so the Code panel shows it alone.

---

## 3. A pattern with a root node and child nodes

`apps/storybook/src/patterns/properties/`: the root documents what the displays **share** (the surface, the row, the select shells, the add trigger, the entry form); each display is a child node with all six pages.

```text
properties/
  api-reference.mdx            the shared parts; links to every child node
  api-reference.stories.tsx
  playground.stories.tsx
  stories.stories.tsx
  behavior.stories.tsx         the row and the parts every display shares
  usages.stories.tsx
  layouts.stories.tsx
  properties-controls.ts
  properties-data.ts
  properties-layouts.tsx
  display/
    assigned/                  one folder per display, laid out like section 1
      api-reference.mdx
      api-reference.stories.tsx
      playground.stories.tsx
      stories.stories.tsx
      behavior.stories.tsx
      usages.stories.tsx
      assigned-controls.ts
      assigned-layouts.tsx
    attachments/               adds layouts.stories.tsx, -canvas.tsx and -data.ts: only what it holds
    date/  date-range/  email/  flag/  people/  person/  phone/  select/  tags/  text/  …
```

Two more families of the same shape:

| Pattern | Root holds | Children |
| --- | --- | --- |
| `collection/` | the view and what every layout shares; `fixtures/` for the data and renderers the stories import; `usages/` with one file per screen, all under the title `Patterns/Collection/Usages` | `layouts/<layout>/` (`calendar`, `data-grid`, `data-table`, `gallery`, `kanban`, `list`), one node each |
| `widgets/` | the parts the families share, with the root `-canvas`, `-controls`, `-data` and `-layouts` files | one node per family (`crm`, `finance`, `gamification`, `productivity`, `stats`); `stats/fixtures/` holds a fixture other folders import |

---

## Rules the trees show

- Titles mirror folders: `<Layer>/<Component>/<Page>`, and a child node nests under its root (`Patterns/Properties/Display/Assigned/Playground`, `Patterns/Collection/Layouts/Kanban/Playground`).
- A part rendered inside a parent is a section of the parent's API Reference, not a node. A part gets a node only when it is a component of its own with its own pages.
- A same-title companion file (`stories/confirm.stories.tsx`, `usages/calendar.stories.tsx`) sorts after the main file by path, so the main file's stories come first.
- Export names must be unique across the files that share a title: a story id is built from the title and the export name, so two `Default` exports under one title collide.
- Every file of the node, companions included, sets `'!autodocs'`.
- A fixture that other folders import by path stays where it is (`records/dialog/create-contact-dialog.tsx` is imported by `collection/`). Search for importers before moving a support file, and update them in the same change.
- A parent folder is not a child node: check a root with `verificar-paginas.sh` and it reads only the root's own files and its same-title companion folders, never a subfolder that has its own `api-reference.mdx`.
