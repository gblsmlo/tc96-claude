---
id: TSF-SUBMIT-02
title: Put server field errors into the form with setErrorMap and bracket names
since: "1.11"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/validation
  - https://tanstack.com/form/latest/docs/reference/classes/FormApi
---

# Put server field errors into the form with setErrorMap and bracket names

When the server rejects a submit with field errors ("email already registered"), those errors
belong to the fields, in the form's state. Kept in a `useState` beside the form, they are
rendered by a second code path, are never cleared when the user edits the field, and leave
`canSubmit` untouched. `formApi.setErrorMap({ onSubmit: { form, fields } })` puts them where the
schema's errors are: each field shows its message, and an edit to that field clears it. Field
names use TanStack Form's syntax, with indexes in brackets (`lines[0].sku`), not a dotted path.

## Bad

```tsx
import { useState } from "react";

type SaveResult = { ok: true } | { ok: false; message: string; fieldErrors: Record<string, string> };

declare function registerAccount(value: { email: string }): Promise<SaveResult>;

function RegisterForm() {
  const [serverErrors, setServerErrors] = useState<Record<string, string>>({});
  const form = useForm({
    defaultValues: { email: "" },
    onSubmit: async ({ value }) => {
      const result = await registerAccount(value);
      if (!result.ok) setServerErrors(result.fieldErrors);
    },
  });
  return (
    <form.Field name="email">
      {(field) => (
        <>
          <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />
          {serverErrors.email && <em role="alert">{serverErrors.email}</em>}
        </>
      )}
    </form.Field>
  );
}
```

## Good

```tsx
type SaveResult =
  | { ok: true }
  | { ok: false; message: string; issues: { path: PropertyKey[]; message: string }[] };

declare function registerAccount(value: { email: string }): Promise<SaveResult>;

function toFieldName(path: ReadonlyArray<PropertyKey>): string {
  return path.reduce<string>(
    (name, key) => (typeof key === "number" ? `${name}[${key}]` : name ? `${name}.${String(key)}` : String(key)),
    "",
  );
}

function RegisterForm() {
  const form = useForm({
    defaultValues: { email: "" },
    onSubmit: async ({ value, formApi }) => {
      const result = await registerAccount(value);
      if (result.ok) return;
      const fields: Record<string, string> = {};
      for (const issue of result.issues) fields[toFieldName(issue.path)] ??= issue.message;
      formApi.setErrorMap({ onSubmit: { form: result.message, fields } });
    },
  });
  return (
    <form.Field name="email">
      {(field) => (
        <>
          <input value={field.state.value} onBlur={field.handleBlur} onChange={(e) => field.handleChange(e.target.value)} />
          {field.state.meta.errors.length > 0 && <em role="alert">{field.state.meta.errors.join(", ")}</em>}
        </>
      )}
    </form.Field>
  );
}
```

`toFieldName(["lines", 0, "sku"])` is `"lines[0].sku"`.

## Notes

- Seen on 1.33.6: after `setErrorMap({ onSubmit: { form: "Could not save", fields: { email:
  "Email taken" } } })` the field shows `["Email taken"]`, `form.state.errors` is
  `["Could not save"]` and `canSubmit` is `false`; editing `email` clears both and `canSubmit` is
  `true` again. A key `"lines.0.sku"` reaches no field; `"lines[0].sku"` does.
- A check that only validates on the server (no save) fits a form validator instead:
  `validators.onSubmitAsync` returning `{ form, fields }`, or `null` when valid. Seen on 1.33.6:
  `onSubmit` is then not called while it returns errors.
- The server builds `issues` from its `ZodError`; what may leave the server:
  `../../../zod/references/rules/error-no-raw-input.md`. A network failure or a 500 is not a field
  error; where that message lives is `react-form`'s decision.
- Per the release notes, `form.setErrorMap` spreads `fields` onto the fields from 1.11; on an older
  version ask to upgrade (`../project.md § 4`).
