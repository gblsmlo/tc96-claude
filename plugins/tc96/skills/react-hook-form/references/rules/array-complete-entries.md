---
id: RHF-ARRAY-04
title: Pass a complete entry to append, prepend, insert and update
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usefieldarray
---

# Pass a complete entry to append, prepend, insert and update

The docs state these methods cannot take `{}`; they need every field's
default. A partial entry gives the new row's missing fields no default: the
inputs start uncontrolled and `isDirty` compares against `undefined`
(`core-default-values.md`).

## Bad

```tsx
type Invoice = { lines: { description: string; qty: number; priceCents: number }[] };

function AddLine({ control }: { control: Control<Invoice> }) {
  const { append } = useFieldArray({ control, name: "lines" });
  return <button type="button" onClick={() => append({ description: "" } as Invoice["lines"][number])}>Add</button>;
}
```

## Good

```tsx
type Line = { description: string; qty: number; priceCents: number };
type Invoice = { lines: Line[] };

const emptyLine: Line = { description: "", qty: 1, priceCents: 0 };

function AddLine({ control }: { control: Control<Invoice> }) {
  const { append } = useFieldArray({ control, name: "lines" });
  return <button type="button" onClick={() => append(emptyLine, { shouldFocus: true })}>Add</button>;
}
```

## Notes

- A typed form rejects the partial entry at compile time; the cast in the
  Bad is how it slips in.
