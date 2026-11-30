# Title and types

The meta has the planned title and uses the typed pattern.

Pass when:
- `title` is `Primitives/Button`.
- The meta ends with `satisfies Meta<typeof Button>`.
- `Meta` and `StoryObj` are imported as types from the package named in `framework.name`.
- Stories are typed with `StoryObj<typeof meta>`.

Fail when:
- The title differs, or a story sets its own title.
- The meta is typed with an annotation (`const meta: Meta`) instead of `satisfies`.
- `Meta` or `StoryObj` come from another package than the framework package.
