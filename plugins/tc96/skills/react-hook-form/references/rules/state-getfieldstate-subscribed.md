---
id: RHF-STATE-08
title: Subscribe to the formState that getFieldState reads, or pass it in
since: "7.25"
docs:
  - https://react-hook-form.com/docs/useform/getfieldstate
---

# Subscribe to the formState that getFieldState reads, or pass it in

`getFieldState(name)` reads from subscriptions that already exist: `isDirty`
needs `dirtyFields`, `isTouched` needs `touchedFields`, `invalid` and `error`
need `errors`, `isValidating` needs `isValidating`. Without them it returns
defaults (`false`, `undefined`) with no warning; an unknown name does the
same.

## Bad

```tsx
function EmailHint() {
  const { getFieldState } = useFormContext<{ email: string }>();
  const { isDirty, error } = getFieldState("email");
  return <p>{error ? error.message : isDirty ? "Unsaved" : ""}</p>;
}
```

## Good

```tsx
function EmailHint() {
  const { getFieldState, control } = useFormContext<{ email: string }>();
  const formState = useFormState({ control, name: "email" });
  const { isDirty, error } = getFieldState("email", formState);
  return <p>{error ? error.message : isDirty ? "Unsaved" : ""}</p>;
}
```

## Notes

- Inside a `Controller`, `fieldState` already holds the same data for its
  field.
