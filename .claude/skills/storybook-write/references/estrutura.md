# The expected file structure

A component is documented in **one stories file**, with optional support files next to it. The trees are the real folders of `tc96-parttens`; read them there before laying out a new component: `apps/storybook/src/primitives/alert/` and `apps/storybook/src/primitives/accordion/`.

Titles are `<Layer>/<Component>` (`Primitives/Alert`, `Patterns/Records/RecordDialog`), explicit in the meta and mirroring the sidebar, not the folder tree.

---

## 1. A component

```text
primitives/alert/
  alert.stories.tsx     the only stories file: meta (component, subcomponents), the default story first, the other states, the test-only stories
  alert-variants.ts     value lists of the look props (variant names, status icons)
  alert-frame.tsx       the width decorator (named -canvas when -frame would read as a part)
```

A larger component adds more support files, still next to the stories file (`primitives/accordion/`):

```text
primitives/accordion/
  accordion.stories.tsx
  accordion-controls.ts
  accordion-frame.tsx
  accordion-layouts.tsx
  accordion-variants.ts
```

| File | Needed when |
| --- | --- |
| `<component>.stories.tsx` | always |
| `-variants.ts` | a look prop has a list of values the stories need |
| `-frame.tsx` / `-canvas.tsx` | the component needs a width or padding to be readable |
| `-controls.ts` | the stories share args or `argTypes` for values docgen cannot know |
| `-layouts.tsx` | a composition is rendered by more than one story |
| `-data.ts` | sample data that more than one story reads |

A support file exists only when it has something to hold. Do not create an empty one to match a tree.

---

## 2. Rules the trees show

- One `<component>.stories.tsx` per component. The `Doc` page is generated from it, so there is no MDX page next to it.
- The meta sets `component` and lists every other part in `subcomponents`.
- Stories that only test set `tags: ['!dev', '!autodocs']` and live in the same file.
- Support files never export stories; a helper the stories file would export goes in a support file (`SB-CSF-09`).
- Export names must be unique within a title: a story id is built from the title and the export name.
- A fixture that other folders import by path stays where it is. Search for importers before moving a support file, and update them in the same change.
- A component still on the older multi-page folder is migrated to this layout: its stories move into the single file, its old `play`s stay as test-only stories, and the old page files are removed.
