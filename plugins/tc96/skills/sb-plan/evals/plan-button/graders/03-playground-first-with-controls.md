# Playground is first and has the right controls

The first story is `Playground`, and its controls cover the props that change how the Button looks or behaves.

## Pass when

- `Playground` is the first row of the story table.
- The list of Playground controls includes `variant`, `size`, `loading` and `disabled`.
- Every control in the list is a prop that exists in `button.tsx`.

## Fail when

- `Playground` is missing, or another story comes before it.
- Any of `variant`, `size`, `loading` or `disabled` is missing from the controls.
- The plan creates a separate story for a prop that should only be a control (for example a story only for `disabled`).
