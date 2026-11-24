# Self-check before delivering

```bash
bash <skill-dir>/scripts/autoverificar.sh src
bash <skill-dir>/scripts/verificar-paginas.sh <component-stories-dir>   # a component on the component pages
```

## Each story file

| # | Check | Rule |
| --- | --- | --- |
| 1 | each story is a **named state**, not a demo | `SB-CSF-04` |
| 2 | what distinguishes the stories is `args` | `SB-CSF-04` |
| 3 | `satisfies Meta<…>` + `StoryObj<typeof meta>` | `SB-CSF-02` |
| 4 | `Meta`/`StoryObj` imported from the framework's package | `SB-CORE-02` |
| 5 | `title` literal, and explicit in `packages/ui` | `SB-CSF-03`, `SB-CSF-10` |
| 6 | no `argTypes` that docgen would already infer; the Playground's own args are the exception | `SB-CSF-08`, `SB-PAGE-06` |
| 7 | one source per prop description: the JSDoc, or the API Reference table when the project forbids comments | `SB-DOC-02` |
| 8 | variations reused by spread, without mutating `Story.args` | `SB-CSF-05` |
| 9 | environment through a decorator/loader, not through `args` | `SB-CTX-03`, `SB-CTX-05` |
| 10 | a non-serializable value goes through `mapping` | `SB-CSF-06` |
| 11 | a non-story export removed or in `excludeStories` | `SB-CSF-09` |
| 12 | the module body has no side effects | `SB-CORE-06` |
| 13 | no story depends on another having run | `SB-CORE-05` |
| 14 | empty and error states exist, or their absence was decided | `TS-TIPO-02` |

**Then, start it and look at the sidebar.** A glob that does not match **raises no error** — it gives an empty sidebar (`SB-CFG-02`). And open the docs page: empty controls are the symptom of a violated `SB-CSF-04`.

## The pages of a component

| # | Check | Rule |
| --- | --- | --- |
| 1 | `api-reference.mdx`, `api-reference.stories.tsx`, `playground.stories.tsx`, `layouts.stories.tsx`, `behavior.stories.tsx`, `usages.stories.tsx` exist; no `stories.stories.tsx` | `SB-PAGE-01` |
| 2 | every story file sets `'!autodocs'`; titles end in the page name | `SB-PAGE-01`, `SB-PAGE-02` |
| 3 | the API Reference MDX is attached (`<Meta of>`) with `name="API Reference"`; its CSF has `'!dev'` and holds `Anatomy` | `SB-PAGE-04` |
| 4 | the API Reference describes the component as it is: no source comparison, no embedded Playground, the four-column props table | `SB-PAGE-05` |
| 5 | the Playground is one story named `Playground`, rendering `Default`, with `argTypes` for texts, look and state props, the `state` when there is a structural state, part toggles and the element switch | `SB-PAGE-06` |
| 6 | Layouts: `Default` first; every other story a formation that serves more than one case, named by its arrangement; no size, variant, look-only state, part toggle, element swap, one-case field body or `play`; `state` the only control | `SB-PAGE-10`, `SB-PAGE-11` |
| 7 | Behavior: one guarantee per story, each with a `play`, each rendering a Layouts formation; one story per non-default look value; one story per formation whose structural state differs | `SB-PAGE-08` |
| 7a | every structural state is shipped by the component and built in `-layouts.tsx` next to each formation; no layout named by a state | `SB-PAGE-12` |
| 8 | Usages: real content; each names and links the formation it fills; a case that only arranges fields fills `Default`; no two usages with the same record and formation | `SB-PAGE-09` |
| 9 | every export and description follows its page's writing rules | `SB-PAGE-11` |
| 10 | every guarantee an old `play` tested still has a `play` | `SB-PAGE-08` |
| 11 | the sidebar shows the five pages in order, `API Reference` and `Playground` as single entries | `SB-PAGE-01` |
| 12 | every API Reference fact traced to the source or the primitive at the installed version: each part's `data-*` attributes, defaults that combine with context, full enumerations | `SB-PAGE-05` |
| 13 | Behavior asserts nothing the story itself writes (an `aria-label`, `type`, a class, a theme rule) and locks in no component bug; every `fn()` asserted; every popup closed; interactive content reachable by keyboard | `SB-PAGE-08` |
| 14 | no axe exception for the component's own classes; a contrast fix, when approved, checked on every surface in every theme and recorded with its ratios | `SB-PAGE-08` |
| 15 | the story tests passed twice in every theme project, and the stories of other places that render a changed component pass | `SB-PAGE-08` |
