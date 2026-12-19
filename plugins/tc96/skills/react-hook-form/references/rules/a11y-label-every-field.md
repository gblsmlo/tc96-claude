---
id: RHF-A11Y-03
title: Label every field with a label tied by a stable id
since: "7.0"
docs:
  - https://react-hook-form.com/advanced-usage#AccessibilityA11y
---

# Label every field with a label tied by a stable id

A `placeholder` disappears when the user types and is not a reliable
accessible name. A `<label htmlFor>` pointing at the input's `id` names the
field for screen readers, widens the click target, and lets tests find the
field by its label. `useId` gives an id that matches between server and
client renders.

## Bad

```tsx
function SearchForm() {
  const { register } = useForm({ defaultValues: { query: "" } });
  return <input placeholder="Search orders" {...register("query")} />;
}
```

## Good

```tsx
function SearchForm() {
  const { register } = useForm({ defaultValues: { query: "" } });
  const id = useId();
  return (
    <>
      <label htmlFor={id}>Search orders</label>
      <input id={id} placeholder="Order number or customer" {...register("query")} />
    </>
  );
}
```

## Notes

- A visually hidden label (a screen-reader-only class) is still a label;
  `aria-label` works when there is no visible text at all.
- A hard-coded `id` breaks when the component renders twice on a page.
