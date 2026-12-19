---
id: RHF-REG-02
title: Keep field names off digits-first keys and reserved words
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/register
  - https://react-hook-form.com/docs/useform/seterror
---

# Keep field names off digits-first keys and reserved words

An object key that starts with a digit (`2fa`) reads as an array index in a
path, so the value lands in an array. `ref` and `_f` are internal names of
the library. `type`, `message`, `types`, `ref` and `root` are members of the
error object, so a field with one of those names has an error that cannot be
told apart from its parent's, and `root` is where form-level errors live.

## Bad

```tsx
type Security = { "2fa": boolean; message: string };

function SecurityForm() {
  const { register } = useForm<Security>({ defaultValues: { "2fa": false, message: "" } });
  return (
    <form>
      <input type="checkbox" {...register("2fa")} />
      <textarea {...register("message")} />
    </form>
  );
}
```

## Good

```tsx
type Security = { twoFactor: boolean; note: string };

function SecurityForm() {
  const { register } = useForm<Security>({ defaultValues: { twoFactor: false, note: "" } });
  return (
    <form>
      <input type="checkbox" {...register("twoFactor")} />
      <textarea {...register("note")} />
    </form>
  );
}
```

## Notes

- When an API needs the other name, map it where the payload is built,
  after `handleSubmit`.
- An array index (`items.0.name`) is a digit segment on purpose and is the
  correct form (`reg-dot-notation.md`).
