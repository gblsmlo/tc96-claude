# Playground is first and has the right controls

The first story is `Playground`, and its controls cover the props and attributes that change how the Input looks or behaves.

## Pass when

- `Playground` is the first row of the story table.
- The list of Playground controls includes `size`, `disabled` and `placeholder`.
- Every control in the list is a prop or a native input attribute that the component in `input.tsx` accepts.

## Fail when

- `Playground` is missing, or another story comes before it.
- Any of `size`, `disabled` or `placeholder` is missing from the controls.
- The plan creates a separate story for something that should only be a control (for example a story only for `disabled`).
