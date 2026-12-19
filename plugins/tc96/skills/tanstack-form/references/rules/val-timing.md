---
id: TSF-VAL-04
title: Pick when the schema runs; validate on submit, then on change, with revalidateLogic
since: "1.17"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/dynamic-validation
  - https://tanstack.com/form/latest/docs/reference/functions/revalidateLogic
---

# Pick when the schema runs; validate on submit, then on change, with revalidateLogic

The validator key decides when a check runs. A form-level schema under `onChange` judges a field
on its first keystroke ("Enter a valid email" after one letter); under `onSubmit` an edit clears
the field's error without re-checking it, so a new invalid value shows nothing until the next
submit. The common wish, quiet until the first submit and live afterwards, is `onDynamic` with
`validationLogic: revalidateLogic()`. Without `validationLogic`, an `onDynamic` validator never
runs, not even on submit.

## Bad

```tsx
const loginSchema = z.object({ email: z.email({ error: "Enter a valid email" }), password: z.string().min(8) });

const emptyLogin: z.input<typeof loginSchema> = { email: "", password: "" };

function LoginForm() {
  const form = useForm({
    defaultValues: emptyLogin,
    validators: { onDynamic: loginSchema }, // no validationLogic: this never runs
    onSubmit: async ({ value }) => console.log(value),
  });
  return null;
}
```

Run on 1.33.6: with `email: "x"`, `handleSubmit()` reports no error and calls `onSubmit`.

## Good

```tsx
const loginSchema = z.object({ email: z.email({ error: "Enter a valid email" }), password: z.string().min(8) });

const emptyLogin: z.input<typeof loginSchema> = { email: "", password: "" };

function LoginForm() {
  const form = useForm({
    defaultValues: emptyLogin,
    validationLogic: revalidateLogic({ mode: "submit", modeAfterSubmission: "change" }),
    validators: { onDynamic: loginSchema },
    onSubmit: async ({ value }) => console.log(value),
  });
  return null;
}
```

Seen on 1.33.6: before the first submit, changes leave no errors and `canSubmit` stays `true`; the
submit puts errors on every invalid field; after it, each change re-checks and clears them.

## Notes

| The form should | Validator key |
| --- | --- |
| judge each field when the user leaves it | `onBlur` (with `handleBlur` wired, `field-wire-handlers.md`) |
| stay quiet until submit, then follow every change | `onDynamic` with `revalidateLogic()` (defaults: `mode: "submit"`, `modeAfterSubmission: "change"`) |
| judge on every keystroke from the start | `onChange`, with errors shown only once touched (`field-error-display.md`) |
| check only at submit, including a server round trip | `onSubmit` / `onSubmitAsync` |

- `onChange`, `onBlur` and `onSubmit` validators (and their async forms) all run when the form is
  submitted; an invalid result blocks `onSubmit` and calls `onSubmitInvalid`.
- `onDynamic` errors are read from `errorMap.onDynamic`; `field.state.meta.errors` includes them.
- Before 1.17 there is no `onDynamic`; use `onBlur` or `onSubmit` from the table.
