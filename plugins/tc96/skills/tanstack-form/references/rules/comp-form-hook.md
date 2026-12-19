---
id: TSF-COMP-01
title: Share field UI through createFormHook and pre-bound field components
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/form-composition
  - https://tanstack.com/form/latest/docs/framework/react/reference/functions/createFormHook
---

# Share field UI through createFormHook and pre-bound field components

The label, input, error text and `aria-*` wiring of a text field are the same in every form. Copied
into each `form.Field` render function, they drift; extracted into a component that takes
`field: AnyFieldApi` as a prop, they lose the field's value type. `createFormHook` binds field
components to the app's form hook: `form.AppField` keeps the `name` type-checked and hands the
component its field through context, typed by `useFieldContext<T>()`.

## Bad

```tsx
import { useForm, type AnyFieldApi } from "@tanstack/react-form";

function TextField({ field, label }: { field: AnyFieldApi; label: string }) {
  return (
    <label>
      {label}
      <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />
    </label>
  );
}

function CompanyForm() {
  const form = useForm({ defaultValues: { name: "", employees: 0 } });
  return <form.Field name="employees">{(field) => <TextField field={field} label="Employees" />}</form.Field>;
}
```

`employees` is a number, yet the text field writes a string into it and nothing flags it.

## Good

```tsx
const { fieldContext, formContext, useFieldContext, useFormContext } = createFormHookContexts();

declare function errorText(errors: ReadonlyArray<unknown>): string; // TSF-FIELD-02

function TextField({ label }: { label: string }) {
  const field = useFieldContext<string>();
  const errors = useSelector(field.store, (state) => state.meta.errors);
  const isTouched = useSelector(field.store, (state) => state.meta.isTouched);
  return (
    <label>
      {label}
      <input value={field.state.value} onBlur={field.handleBlur} onChange={(e) => field.handleChange(e.target.value)} />
      {isTouched && errors.length > 0 && <em role="alert">{errorText(errors)}</em>}
    </label>
  );
}

function SubmitButton({ label }: { label: string }) {
  const form = useFormContext();
  return (
    <form.Subscribe selector={(state) => state.isSubmitting}>
      {(isSubmitting) => <button type="submit" disabled={isSubmitting}>{label}</button>}
    </form.Subscribe>
  );
}

export const { useAppForm, withForm } = createFormHook({
  fieldContext,
  formContext,
  fieldComponents: { TextField },
  formComponents: { SubmitButton },
});

function CompanyForm() {
  const form = useAppForm({ defaultValues: { name: "", employees: 0 } });
  return (
    <form.AppForm>
      <form.AppField name="name">{(field) => <field.TextField label="Name" />}</form.AppField>
      <form.SubmitButton label="Save" />
    </form.AppForm>
  );
}
```

## Notes

- `errorText` is the project's one error formatter, written once as `field-error-display.md`
  shows; it turns schema issue objects into their messages.
- One `createFormHookContexts()` and one `createFormHook()` per app, each in its own module; a
  field component imports `useFieldContext` from that module, never from another call
  (`../composition.md § createFormHook`).
- `useAppForm` takes every `useForm` option; plain `form.Field` still works on it.
- Form components (`formComponents`) render inside `form.AppForm`, which provides their context.
