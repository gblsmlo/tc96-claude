---
id: RHF-STATE-07
title: Replace a field array with useFieldArray's replace, not setValue
since: "7.15"
docs:
  - https://react-hook-form.com/docs/usefieldarray
  - https://react-hook-form.com/docs/useform/setvalue
---

# Replace a field array with useFieldArray's replace, not setValue

`useFieldArray` keeps its own list of rows and their generated ids.
`setValue("items", next)` changes the values under it, and the docs
recommend `replace`, the purpose-built API, which remounts the rows with new
ids so `fields`, keys and values stay in step.

## Bad

```tsx
type Order = { items: { sku: string; qty: number }[] };

function LoadTemplate({ template }: { template: Order["items"] }) {
  const { setValue } = useFormContext<Order>();
  return <button type="button" onClick={() => setValue("items", template)}>Use template</button>;
}
```

## Good

```tsx
type Order = { items: { sku: string; qty: number }[] };

function LoadTemplate({ template }: { template: Order["items"] }) {
  const { control } = useFormContext<Order>();
  const { replace } = useFieldArray({ control, name: "items" });
  return <button type="button" onClick={() => replace(template)}>Use template</button>;
}
```

## Notes

- Only one `useFieldArray` per name may exist (`array-one-hook-per-name.md`):
  call `replace` from the component that owns the hook, or pass it down.
  The Good above is that owner.
- One row: `update(index, row)` (7.11.0).
