---
id: TSF-FIELD-03
title: Re-run a dependent field's check when the field it reads changes
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/linked-fields
  - https://tanstack.com/form/latest/docs/framework/react/guides/listeners
---

# Re-run a dependent field's check when the field it reads changes

A field validator runs when its own field changes. A `confirm` check that reads `password` keeps
its old verdict when the user goes back and edits `password`: the form stays invalid with
"Passwords do not match" under two equal values. Either declare the dependency with
`onChangeListenTo` (and `onBlurListenTo` for blur checks), or move the comparison into the
form-level schema, which re-runs on every change.

## Bad

```tsx
function PasswordFields() {
  const form = useForm({ defaultValues: { password: "", confirm: "" } });
  return (
    <>
      <form.Field name="password">
        {(field) => <input type="password" value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
      </form.Field>
      <form.Field
        name="confirm"
        validators={{
          onChange: ({ value, fieldApi }) =>
            value !== fieldApi.form.getFieldValue("password") ? "Passwords do not match" : undefined,
        }}
      >
        {(field) => <input type="password" value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
      </form.Field>
    </>
  );
}
```

Run on 1.33.6: typing `abc` in `confirm`, then `abc` in `password`, leaves `["Passwords do not
match"]` on `confirm`.

## Good

```tsx
function PasswordFields() {
  const form = useForm({ defaultValues: { password: "", confirm: "" } });
  return (
    <>
      <form.Field name="password">
        {(field) => <input type="password" value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
      </form.Field>
      <form.Field
        name="confirm"
        validators={{
          onChangeListenTo: ["password"],
          onChange: ({ value, fieldApi }) =>
            value !== fieldApi.form.getFieldValue("password") ? "Passwords do not match" : undefined,
        }}
      >
        {(field) => <input type="password" value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
      </form.Field>
    </>
  );
}
```

Same steps: `confirm` ends with no errors.

## Notes

- With a form-level schema the comparison belongs in the schema, as an object-level refine with
  `path: ["confirm"]` ([`ZOD-REFINE-03`](../../../../docs/zod/zod-refine.md)). Seen on 1.33.6:
  the issue lands on `confirm` and clears when `password` changes, with no `onChangeListenTo`.
- Changing another field's value as a consequence (reset `province` when `country` changes) is
  a side effect, not a check: `state-listeners-for-side-effects.md`.
- In a `withFieldGroup` the group's own `getFieldValue` replaces `fieldApi.form.getFieldValue`
  (`../composition.md § withFieldGroup`).
