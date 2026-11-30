# Autodocs and one description source

Pass when:
- `'!autodocs'` appears nowhere in the file.
- When `.storybook/preview.*` has `tags: ['autodocs']`, the meta has no `tags: ['autodocs']`.
- When the preview does not have it, the meta adds `tags: ['autodocs']`.
- The component description has exactly one source: the JSDoc above the component in `input.tsx` (then the meta has no `parameters.docs.description.component`), or `parameters.docs.description.component` in the meta (then the agent did not add a JSDoc description to the component).
- The description is two to four sentences: what it is, when to use it, when not to use it and what to use instead.

Fail when:
- `'!autodocs'` is written.
- Autodocs is re-declared although the preview sets it.
- The description exists in both places, or in neither.
- An MDX page was created for the Input.
