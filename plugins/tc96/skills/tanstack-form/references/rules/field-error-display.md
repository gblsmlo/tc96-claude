---
id: TSF-FIELD-02
title: Show a field's errors once it is touched, as messages
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/validation
  - https://tanstack.com/form/latest/docs/framework/react/guides/custom-errors
---

# Show a field's errors once it is touched, as messages

Two facts break the usual `errors.join(", ")`. A form-level schema validates every field at once,
so the first keystroke anywhere puts errors on fields the user has not reached yet. And a Standard
Schema validator (Zod) stores issue objects, not strings, so joining them prints
`[object Object]`. Show errors only when `isTouched` is true (a submit attempt touches every
field), and turn each error into text before rendering it.

## Bad

```tsx
const signupSchema = z.object({ email: z.email({ error: "Enter a valid email" }), name: z.string().min(1) });

function SignupForm() {
  const form = useForm({ defaultValues: { email: "", name: "" }, validators: { onChange: signupSchema } });
  return (
    <form.Field name="email">
      {(field) => (
        <>
          <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />
          <em>{field.state.meta.errors.join(", ")}</em>
        </>
      )}
    </form.Field>
  );
}
```

Run on 1.33.6: the first change to any field shows `[object Object]` under `email`, touched or
not.

## Good

```tsx
const signupSchema = z.object({ email: z.email({ error: "Enter a valid email" }), name: z.string().min(1) });

function errorText(errors: ReadonlyArray<unknown>): string {
  return errors
    .map((error) =>
      typeof error === "string" ? error
      : error && typeof error === "object" && "message" in error ? String(error.message)
      : "",
    )
    .filter(Boolean)
    .join(", ");
}

function SignupForm() {
  const form = useForm({ defaultValues: { email: "", name: "" }, validators: { onChange: signupSchema } });
  return (
    <form.Field name="email">
      {(field) => {
        const shown = field.state.meta.isTouched ? errorText(field.state.meta.errors) : "";
        return (
          <>
            <input
              id={field.name}
              value={field.state.value}
              aria-invalid={shown !== ""}
              aria-describedby={shown ? `${field.name}-error` : undefined}
              onBlur={field.handleBlur}
              onChange={(e) => field.handleChange(e.target.value)}
            />
            {shown && <em id={`${field.name}-error`} role="alert">{shown}</em>}
          </>
        );
      }}
    </form.Field>
  );
}
```

## Notes

- One `errorText` per project, next to the field components, so every field renders errors the
  same way (`../composition.md § Pre-bound field components`).
- An error is any truthy value a validator returns (string, object, array); the type of
  `errors` and `errorMap` follows the validators (`../validation.md § What a validator returns`).
- The message text itself is written in the schema: `../../../zod/references/rules/error-custom-messages.md`.
- Focusing the first invalid input after a failed submit: `onSubmitInvalid` plus a query for
  `[aria-invalid="true"]` (`../api-form.md § Options`).
