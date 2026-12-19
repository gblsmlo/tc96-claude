---
id: RHF-STATE-01
aliases: [RHF-CTX-01]
title: Read form state in a nested component with useFormState, not from useFormContext
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useformstate
  - https://react-hook-form.com/docs/useformcontext
---

# Read form state in a nested component with useFormState, not from useFormContext

The `formState` Proxy subscribes the component whose render read it.
Destructuring `formState` from `useFormContext()` hands a child the root's
object: the first render shows the right value, later changes do not
re-render the child. `useFormState({ control })` subscribes the child
itself, and only to what it reads, so the rest of the form does not re-render
with it.

## Bad

```tsx
function SaveButton() {
  const { formState: { isDirty, isSubmitting } } = useFormContext<{ title: string }>();
  return <button disabled={!isDirty || isSubmitting}>Save</button>;
}
```

## Good

```tsx
function SaveButton() {
  const { control } = useFormContext<{ title: string }>();
  const { isDirty, isSubmitting } = useFormState({ control });
  return <button disabled={!isDirty || isSubmitting}>Save</button>;
}
```

## Notes

- `name` narrows the subscription to some fields (`useFormState({ control, name: "email" })`).
- The `<FormState control render>` component does the same in JSX.
- Reading `formState` from props passed down by the root re-renders every
  consumer on any change: give each its own `useFormState`
  (`../reading-state.md § When the form renders too often`).
