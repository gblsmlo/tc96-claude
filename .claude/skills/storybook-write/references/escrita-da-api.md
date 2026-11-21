# Writing the API Reference

Rules: `SB-PAGE-04`, `SB-PAGE-05`. Template: `${CLAUDE_SKILL_DIR}/assets/api-reference.template.mdx`.

## Page order

Title · one or two sentences on what it is and when to reach for it · links to the other pages · `Import` · `Anatomy` · one section per part, in anatomy order (outermost first) · `Exports`, when the barrel exports something that is not a part · `Accessibility and theme`.

The code block under `Anatomy` shows the same props the `Anatomy` story renders.

## The opening sentence of a part

- Say what the part is, then what it renders: the element and, when it has one, the role (``A `div` with `role="alert"` ``). Name the base when the part is an alias (``Alias for `Menu.Root` from Base UI``).
- Present tense, third person, no "This component…" and no repetition of the name. One idea per sentence.
- Behavior a consumer cannot see in the types goes here: what the part does on its own, what it never does (fetch, sort, persist), and when it renders nothing.

## The props table

- List the props the component defines or changes, and the ones a consumer has to set. Inherited props go in one line after the table (``Also takes every prop of a `div`.``), with no table of their own.
- Four columns, always in this order: `Prop`, `Type`, `Default`, `Description`. A prop with no default shows `-`; a required prop shows `required`.
- Order: required props first, then by importance (variant and size before flags, flags before callbacks).
- Types as the consumer writes them: string unions as quoted literals joined by "or" (`"default"` or `"large"`), callbacks as a full signature (`(value: string) => void`), never `any` or `Function` as a shorthand. When the source type really is `any` (a wrapper that drops a generic), write `any` and say what the consumer must do (narrow the value in the callback).
- Each description starts with a verb in the third person (`Controls…`, `Sets…`, `Called when…`), says the effect and fits in one line. A boolean reads `When true, …`.
- A part with no props of its own has no table, only the "Also takes" line.
- A component that only styles a library primitive defines no props of its own: list the props a consumer sets for that component's job (state, form, naming) with the library's types and defaults, and cover the rest with the "Also takes" line.
- A long callback type that overflows the column: write its parameters' type names (`(open: boolean, details: ChangeEventDetails) => void`) and say what `ChangeEventDetails` holds in a sentence after the table.
- A union with more than five members does not fit the `Type` column: write the type's name (`ButtonSize`) or `string union`, and list the values on one line after the table (``Values of `size`: `"xs"`, `"sm"`, …``), in source order.
- Check every row against the source: name, union members, default, and for each `data-*` the part that actually sets it. The page is not type-checked.

## CSS variables

A part that reads CSS variables (`--avatar-size`, `--cell-size`) gets a table after its attributes: `Variable | Default | Description`, the default as the source writes it plus its value (`--spacing(8)`, 32px). A variable that acts as the size API is documented here, never as an invented prop.

## Exports

A function, type, alias or namespace the barrel exports that is not a part (`badgeVariants`, `ButtonProps`, `CollapsibleContent`, `CheckboxPrimitive`) gets one row each in a table `Export | Kind | Description`: the kind (`function`, `hook`, `type`, `component`, `namespace`, `context`, `constant`), what it is for, and the signature in backticks when it is short (`badgeVariants({ variant, size, className }) => string`). No example: examples belong to `Usages`. A manager or hook with methods (`toastManager`) gets a `Method | Type | Default | Description` table.

## Attributes and facts

- The attributes table (`Attribute`, `Values`, `Description`) lists every `data-*` a consumer can style or query: `data-slot`, variants and states. Leave it out only when the part sets none.
- A fact the tables do not show gets its own sentence after them ("Every variant has the same 1px `border`").
- **Describe the component as it is, never against its source.** No mention of COSS, shadcn, "upstream", "this workspace changed" or a decision date. The comparison belongs to the component's internal docs.
- Accessibility decisions and measures stay in the component's accessibility doc; the page says only what the consumer has to pass (``label the icon with `aria-label` ``) and which theme rules the component needs.
- Examples belong to `Usages` and `Layouts`; the Playground is linked, not embedded.

## Form

- English, Markdown with GitHub tables (the project needs `remark-gfm` in the MDX compile options). Code, props, values and elements in backticks; string values quoted (`"default"`).
- Separate every MDX block with a blank line.
- Write code as fenced blocks. A `code={…}` attribute loses its leading indentation; for a long snippet, import a file with `?raw` and pass it to `<Source>`.
- Links to other pages use `?path=/story/<id>` or `?path=/docs/<id>`; story ids come from the export name (`ErrorVariant` → `error-variant`), so check them in `index.json` after a rename.
