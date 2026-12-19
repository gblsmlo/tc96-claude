---
id: RHF-CORE-01
title: Give every field a default in defaultValues
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform#defaultValues
  - https://react-hook-form.com/docs/useform/formstate
---

# Give every field a default in defaultValues

`defaultValues` is the form's contract: `isDirty` and `dirtyFields` compare
against it, `reset()` returns to it, and a controlled input reads its first
value from it. A field missing from it starts as `undefined`: the input is
uncontrolled on the first render and React warns when it turns controlled,
`isDirty` compares against `undefined`, and a cleared field stays dirty.

## Bad

```tsx
type Contact = { name: string; email: string; phone: string };

function ContactForm() {
  const { register, formState: { isDirty } } = useForm<Contact>({
    defaultValues: { name: "" }, // email and phone start undefined
  });
  return (
    <form>
      <input {...register("name")} />
      <input {...register("email")} />
      <input {...register("phone")} />
      <button disabled={!isDirty}>Save</button>
    </form>
  );
}
```

Typing in `email` and deleting it leaves the form dirty, because `""` is not
`undefined`.

## Good

```tsx
type Contact = { name: string; email: string; phone: string };

const emptyContact: Contact = { name: "", email: "", phone: "" };

function ContactForm() {
  const { register, formState: { isDirty } } = useForm<Contact>({ defaultValues: emptyContact });
  return (
    <form>
      <input {...register("name")} />
      <input {...register("email")} />
      <input {...register("phone")} />
      <button disabled={!isDirty}>Save</button>
    </form>
  );
}
```

Every field exists from the first render, and a field put back to its
default is clean again.

## Notes

- The default of a text field is `""`, of a number field a number or `null`,
  of a select the first option's value or `""`; never `undefined`.
- A conditional field needs its default too, even while hidden.
- Data loaded from a server is not a default: `remote-values-option.md`.
- `File` objects and class instances (dates of a date library, decimals) are
  not compared for dirtiness; keep them out of `defaultValues` or accept
  that `isDirty` ignores them.
