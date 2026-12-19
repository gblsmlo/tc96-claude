---
id: RHF-REG-01
title: Write field names in dot notation, array indexes included
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/register
---

# Write field names in dot notation, array indexes included

A field name is a path into the values object. react-hook-form reads only
dot notation: `items.0.name`. A bracket path (`items[0].name`) does not
resolve to the array, so the value is stored under a literal key and the
schema never sees it where it expects it.

## Bad

```tsx
type Order = { items: { name: string }[] };

function ItemRow({ index }: { index: number }) {
  const { register } = useFormContext<Order>();
  // @ts-expect-error bracket paths are not FieldPath<Order>
  return <input {...register(`items[${index}].name`)} />;
}
```

## Good

```tsx
type Order = { items: { name: string }[] };

function ItemRow({ index }: { index: number }) {
  const { register } = useFormContext<Order>();
  return <input {...register(`items.${index}.name`)} />;
}
```

## Notes

- With a typed form the compiler rejects the bracket form; in a form typed
  as `FieldValues` (or in JavaScript) it compiles and fails at runtime.
- `register("name.firstName.0")` produces `{ name: { firstName: [value] } }`:
  a numeric segment after a dot is an array index.
