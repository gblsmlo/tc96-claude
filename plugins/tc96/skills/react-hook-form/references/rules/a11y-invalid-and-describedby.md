---
id: RHF-A11Y-01
title: Mark a field with an error aria-invalid and tie the message with aria-describedby
since: "7.0"
docs:
  - https://react-hook-form.com/advanced-usage#AccessibilityA11y
---

# Mark a field with an error aria-invalid and tie the message with aria-describedby

A screen reader announces a field's name and state when it gets focus. The
error message is read with it only when the input points at the message's
`id` through `aria-describedby`; `aria-invalid` announces the invalid state.
Without both, the user hears "Email, edit text" and never the problem.

## Bad

```tsx
function EmailField() {
  const { register, formState: { errors } } = useFormContext<{ email: string }>();
  return (
    <>
      <label htmlFor="email">Email</label>
      <input id="email" {...register("email")} />
      {errors.email && <span className="error">{errors.email.message}</span>}
    </>
  );
}
```

## Good

```tsx
function EmailField() {
  const { register, control } = useFormContext<{ email: string }>();
  const { errors } = useFormState({ control, name: "email" });
  const id = useId();
  const errorId = `${id}-error`;
  return (
    <>
      <label htmlFor={id}>Email</label>
      <input
        id={id}
        {...register("email")}
        aria-invalid={errors.email ? true : undefined}
        aria-describedby={errors.email ? errorId : undefined}
      />
      {errors.email && <p id={errorId} role="alert">{errors.email.message}</p>}
    </>
  );
}
```

## Notes

- `aria-invalid={errors.x ? true : undefined}` (or `fieldState.invalid || undefined`)
  omits the attribute on valid fields; `!!errors.x` writes
  `aria-invalid="false"` on every field.
- Write this once in a field component (`ctrl-fieldpath-name.md`).
- The Bad also reads state from context (`state-useformstate-nested.md`).
