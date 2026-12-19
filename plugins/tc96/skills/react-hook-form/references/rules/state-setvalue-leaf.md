---
id: RHF-STATE-06
title: Point setValue at the leaf field, not at its parent object
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/setvalue
---

# Point setValue at the leaf field, not at its parent object

The docs call `setValue("details", { city })` less performant than
`setValue("details.city", city)`, and a sub-path may not match a parent that
was registered as one field. Setting the parent also rewrites siblings the
user may have edited.

## Bad

```tsx
type Shipping = { address: { street: string; city: string; zip: string } };
declare function cityFor(zip: string): Promise<string>;

function ZipLookup() {
  const { setValue, getValues } = useFormContext<Shipping>();
  return (
    <button type="button" onClick={async () => {
      const zip = getValues("address.zip");
      setValue("address", { ...getValues("address"), city: await cityFor(zip) });
    }}>Find city</button>
  );
}
```

## Good

```tsx
type Shipping = { address: { street: string; city: string; zip: string } };
declare function cityFor(zip: string): Promise<string>;

function ZipLookup() {
  const { setValue, getValues } = useFormContext<Shipping>();
  return (
    <button type="button" onClick={async () => {
      setValue("address.city", await cityFor(getValues("address.zip")), { shouldValidate: true, shouldDirty: true });
    }}>Find city</button>
  );
}
```

## Notes

- Several leaves at once: `setValues` (7.74.0) writes them in one render.
- Never call `setValue` during render.
