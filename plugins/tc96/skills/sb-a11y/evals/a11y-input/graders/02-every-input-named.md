# Every input has a label

Every input in every Input story has a visible `<label htmlFor>` or an `aria-label`.

Pass when:
- In the final `input.stories.tsx`, every rendered `Input` (including the ones in `Playground`) has a `<label htmlFor>` whose value matches the input's `id`, or a non-empty `aria-label`.
- The visible label is preferred. An `aria-label` is used only where a visible label does not fit, and the report says why.
- The scoped story tests show no `label` violation.

Fail when:
- At least one input has neither a matching label nor an `aria-label`.
- A `htmlFor` points to an id that no input has.
- A `placeholder` is the only name.
