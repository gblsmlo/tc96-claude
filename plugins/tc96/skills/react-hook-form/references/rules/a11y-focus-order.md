---
id: RHF-A11Y-04
title: Check that registration order matches visual order in multi-column forms
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform#shouldFocusError
---

# Check that registration order matches visual order in multi-column forms

On a failed submit, `shouldFocusError` focuses the first field with an error
in registration order, which is render order, not screen order. A layout
that renders the right column first, or a CSS grid that reorders fields,
sends focus to a field below or beside the one the user expects.

## Bad

```tsx
function ShippingForm() {
  const { register } = useForm({ defaultValues: { name: "", notes: "" } });
  return (
    <form style={{ display: "grid", gridTemplateAreas: '"name notes"' }}>
      <textarea style={{ gridArea: "notes" }} {...register("notes")} />
      <input style={{ gridArea: "name" }} {...register("name")} />
    </form>
  );
}
```

`notes` is registered first, so an error on both focuses `notes`, on the
right.

## Good

```tsx
function ShippingForm() {
  const { register } = useForm({ defaultValues: { name: "", notes: "" } });
  return (
    <form style={{ display: "grid", gridTemplateAreas: '"name notes"' }}>
      <input style={{ gridArea: "name" }} {...register("name")} />
      <textarea style={{ gridArea: "notes" }} {...register("notes")} />
    </form>
  );
}
```

## Notes

- When the order cannot follow the screen, turn `shouldFocusError` off and
  call `setFocus(name)` in `handleSubmit`'s invalid callback with the name you
  choose.
