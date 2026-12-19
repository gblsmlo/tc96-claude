---
id: RHF-CTRL-03
title: Call useController once per component
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usecontroller
---

# Call useController once per component

Each `useController` call opens its own subscription; two in one component
re-render it for either field. The docs recommend one call per component,
or `Controller` for inline use. It is a performance rule: two calls work.

## Bad

```tsx
type Range = { from: string; to: string };

function DateRange({ control }: { control: Control<Range> }) {
  const { field: fromField } = useController({ control, name: "from" });
  const { field: toField } = useController({ control, name: "to" });
  return (
    <>
      <input type="date" {...fromField} />
      <input type="date" {...toField} />
    </>
  );
}
```

## Good

```tsx
type Range = { from: string; to: string };

function DateInput({ control, name }: { control: Control<Range>; name: "from" | "to" }) {
  const { field } = useController({ control, name });
  return <input type="date" {...field} />;
}

function DateRange({ control }: { control: Control<Range> }) {
  return (
    <>
      <DateInput control={control} name="from" />
      <DateInput control={control} name="to" />
    </>
  );
}
```

## Notes

- Inline in a form's JSX, `<Controller>` per field does the same without a
  new component.
- When one widget truly edits two fields, keep the two calls and rename
  `field` for each, as the docs say.
