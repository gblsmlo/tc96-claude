---
id: RHF-ARRAY-05
title: Use one useFieldArray per array name, with a fixed name
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usefieldarray
---

# Use one useFieldArray per array name, with a fixed name

Each `useFieldArray` keeps its own state; two hooks on the same name diverge
on the first action. The docs also state dynamic names are not supported.
Call the hook once, in the component that owns the list, and pass its
methods down.

## Bad

```tsx
type Invoice = { lines: { description: string }[] };

function AddLineButton({ control }: { control: Control<Invoice> }) {
  const { append } = useFieldArray({ control, name: "lines" });
  return <button type="button" onClick={() => append({ description: "" })}>Add</button>;
}

function LineList({ control }: { control: Control<Invoice> }) {
  const { fields } = useFieldArray({ control, name: "lines" });
  return <ul>{fields.map((f) => <li key={f.id}>{f.description}</li>)}</ul>;
}
```

## Good

```tsx
type Invoice = { lines: { description: string }[] };

function Lines({ control }: { control: Control<Invoice> }) {
  const { fields, append } = useFieldArray({ control, name: "lines" });
  return (
    <>
      <ul>{fields.map((f) => <li key={f.id}>{f.description}</li>)}</ul>
      <button type="button" onClick={() => append({ description: "" })}>Add</button>
    </>
  );
}
```

## Notes

- A nested array (`sections.${i}.lines`) gets one hook per section, inside
  the section's component; that name is per row, not dynamic in time.
