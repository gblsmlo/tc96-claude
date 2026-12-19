---
id: RHF-CTRL-07
title: Type a reusable field's name as FieldPath<T>, not string
since: "7.0"
docs:
  - https://react-hook-form.com/ts
  - https://react-hook-form.com/docs/usecontroller
---

# Type a reusable field's name as FieldPath<T>, not string

A reusable field component is generic over the form. With `name: string` the
component compiles for any text, so a typo is a field that never validates
and never submits, found at runtime. `FieldPath<T>` ties the prop to the
form's paths: it autocompletes, and a wrong name fails the build.

## Bad

```tsx
function TextField({ control, name, label }: { control: Control<any>; name: string; label: string }) {
  const { field, fieldState } = useController({ control, name });
  const id = useId();
  return (
    <>
      <label htmlFor={id}>{label}</label>
      <input id={id} {...field} value={field.value ?? ""} aria-invalid={fieldState.invalid || undefined} />
    </>
  );
}
```

## Good

```tsx
type TextFieldProps<T extends FieldValues> = { control: Control<T>; name: FieldPath<T>; label: string };

function TextField<T extends FieldValues>({ control, name, label }: TextFieldProps<T>) {
  const { field, fieldState } = useController({ control, name });
  const id = useId();
  return (
    <>
      <label htmlFor={id}>{label}</label>
      <input id={id} {...field} value={field.value ?? ""} aria-invalid={fieldState.invalid || undefined} />
    </>
  );
}

function ProfileForm() {
  const { control } = useForm({ defaultValues: { name: "", email: "" } });
  // name="emial" would not compile
  return <TextField control={control} name="email" label="Email" />;
}
```

## Notes

- `useController` on a native input here is justified (`core-register-or-controller.md`):
  the component owns the label, the id and the error wiring once
  (`a11y-invalid-and-describedby.md`).
- The type of `control` decides `T`; a `control` from an untyped
  `useFormContext()` makes `FieldPath<T>` any string (`ctx-generic-usecontext.md`).
