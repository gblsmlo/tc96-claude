---
id: RHF-CTX-04
title: Pass control as a prop to a field reused across forms; read context in a section
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usecontroller
  - https://react-hook-form.com/docs/useformcontext
---

# Pass control as a prop to a field reused across forms; read context in a section

A field component used by many forms cannot name their types; the form's
type reaches it only through the type of the `control` it receives.
Reading `control` from context inside it gives `Control<FieldValues>`, so
`name` stops being checked. A section component of one form does the
opposite: it knows the type and reads the context with it. The prop carries
the type, one level down, which is not prop drilling.

## Bad

```tsx
function EmailField<T extends FieldValues>({ name }: { name: FieldPath<T> }) {
  const { field } = useController({ name }); // control from context: Control<FieldValues>
  return <input type="email" {...field} />;
}
```

## Good

```tsx
function EmailField<T extends FieldValues>({ control, name }: { control: Control<T>; name: FieldPath<T> }) {
  const { field } = useController({ control, name });
  return <input type="email" {...field} value={field.value ?? ""} />;
}

type Signup = { email: string; backupEmail: string };

function ContactSection() {
  const { control } = useFormContext<Signup>();
  return (
    <>
      <EmailField control={control} name="email" />
      <EmailField control={control} name="backupEmail" />
    </>
  );
}
```

## Notes

| Component | Gets the form from |
| --- | --- |
| a section of one form | `useFormContext<Form>()` (`ctx-generic-usecontext.md`) |
| a field reused across forms | `control: Control<T>` prop |
| inline `Controller` in the form's own JSX | the `control` already in scope |

- An optional `control` with a fallback to context has the same loss: the
  fallback's type is `FieldValues`.
