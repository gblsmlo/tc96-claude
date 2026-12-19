---
id: RHF-STATE-12
title: Know that field-level shouldUnregister also drops the field's default
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usecontroller
  - https://react-hook-form.com/docs/useform#shouldUnregister
---

# Know that field-level shouldUnregister also drops the field's default

`shouldUnregister: true` on `register`, `Controller` or `useController`
removes the value on unmount, and the `useController` docs add that its
`defaultValues` entry goes with it. A field that mounts again starts without
a default: uncontrolled at first, and `isDirty` compares against `undefined`.

## Bad

```tsx
function PromoCode({ show }: { show: boolean }) {
  const { control } = useFormContext<{ promo: string }>();
  return show ? (
    <Controller control={control} name="promo" shouldUnregister render={({ field }) => <input {...field} />} />
  ) : null;
}
```

Hide and show it again: `promo` comes back with no default.

## Good

```tsx
function PromoCode({ show }: { show: boolean }) {
  const { control, unregister } = useFormContext<{ promo: string }>();
  useEffect(() => {
    if (!show) unregister("promo", { keepDefaultValue: true });
  }, [show, unregister]);
  return show ? <Controller control={control} name="promo" render={({ field }) => <input {...field} />} /> : null;
}
```

## Notes

- The form-level option is incompatible with field arrays
  (`array-no-shouldunregister.md`).
