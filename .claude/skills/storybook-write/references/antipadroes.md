# Antipatterns, with IDs

| Antipattern | ID | Satellite |
| --- | --- | --- |
| A story as a demo, with no named state | `SB-CSF-04` | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| State embedded in `render` | `SB-CSF-04` | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| One story per props combination | § 7.2 of the satellite | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| `useState` in `render` to simulate a control | `SB-CSF-07` | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| Mutating `Story.args` to compose a variation | `SB-CSF-05` | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| `title` mirroring the folder tree | `SB-CSF-03` | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| `title` from a template string or a computed value | `SB-CSF-03` | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| `argTypes` copying the component's type | `SB-CSF-08` | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| A `Meta<…>` annotation instead of `satisfies` | `SB-CSF-02` | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| A non-serializable value in a control, without `mapping` | `SB-CSF-06` | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| A helper exported from the stories file | `SB-CSF-09` | [Storybook - Stories e Args](../../../referencias/storybook-stories-e-args.md) |
| A side effect in the module body | `SB-CORE-06` | [Storybook](../../../referencias/storybook.md) |
| A story that depends on another | `SB-CORE-05` | [Storybook](../../../referencias/storybook.md) |
| `Meta`/`StoryObj` from the renderer | `SB-CORE-02` | [Storybook](../../../referencias/storybook.md) |
| Documenting in `argTypes` what the JSDoc already says | `SB-DOC-02` | [Storybook - Docs e Autodocs](../../../referencias/storybook-docs-e-autodocs.md) |
| A story that is a prose article | `SB-DOC-03` | [Storybook - Docs e Autodocs](../../../referencias/storybook-docs-e-autodocs.md) |
| Turning on autodocs file by file | `SB-DOC-01` | [Storybook - Docs e Autodocs](../../../referencias/storybook-docs-e-autodocs.md) |
| A pretty docs page with empty controls | `SB-CSF-04` | [Storybook - Docs e Autodocs](../../../referencias/storybook-docs-e-autodocs.md) |
| `subcomponents` used as a folder | § 6.5 of the satellite | [Storybook - Docs e Autodocs](../../../referencias/storybook-docs-e-autodocs.md) |
| `globals` where `args` was correct | `SB-CTX-05` | [Storybook - Decorators e Contexto](../../../referencias/storybook-decorators-e-contexto.md) |
| A provider repeated per story file | `SB-CTX-03` | [Storybook - Decorators e Contexto](../../../referencias/storybook-decorators-e-contexto.md) |
| A `packages/ui` component that requires routing | `SB-TS-08` / `SB-RV-06` | the path note |
| A `play` in a presentation story (Playground, Layouts) | `SB-PAGE-06`, `SB-PAGE-10` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| A gallery story with every variant side by side | `SB-PAGE-06` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| A Layouts story that toggles a part, swaps the element or changes a prop | `SB-PAGE-10` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| A layout per state (`Loading`, `Disabled`) or per formation × state, or a skeleton the component does not ship | `SB-PAGE-12` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| An API Reference that compares with COSS/shadcn or embeds the Playground | `SB-PAGE-05` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| MDX API Reference next to a still-generated autodocs page | `SB-PAGE-02` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| A Playground per variant, or a Playground whose argTypes repeat docgen | `SB-PAGE-06` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| A guarantee dropped when an old story moved | `SB-PAGE-08` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| A `Stories` page next to Layouts (each value as its own story) | `SB-PAGE-07` (retired) | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| A layout named by purpose or by a component it uses (`LaunchChecklist`, `Editor`) | `SB-PAGE-11` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| A one-case field body promoted to a layout ("Select duration") | `SB-PAGE-10` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| A Behavior story with its own composition instead of a Layouts formation | `SB-PAGE-08` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| A Usage that does not name its formation, or carries one Layouts lacks | `SB-PAGE-09` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
| Two usages with the same record and the same formation | `SB-PAGE-09` | [Storybook - Páginas de Componente](../../../referencias/storybook-paginas-de-componente.md) |
