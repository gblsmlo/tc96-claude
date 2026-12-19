---
id: RHF-CTX-03
title: Call useFormContext with the form's type
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useformcontext
  - https://react-hook-form.com/ts
---

# Call useFormContext with the form's type

`useFormContext()` with no generic returns `UseFormReturn<FieldValues>`,
where every string is a valid field name. A section component that knows
which form it belongs to then loses name checking: a typo compiles and the
field never submits.

## Bad

```tsx
function AddressSection() {
  const { register } = useFormContext();
  return <input {...register("adress.city")} />; // typo compiles
}
```

## Good

```tsx
type Profile = { name: string; address: { city: string } };

function AddressSection() {
  const { register } = useFormContext<Profile>();
  return <input {...register("address.city")} />;
}
```

## Notes

- The generic is a type assertion, not a check: the provider above must hold
  a form of that type. Export the type next to the schema it derives from
  (`val-derive-form-type.md`).
- A reusable field used by several forms takes `control` by prop instead
  (`ctx-control-prop-for-reusable.md`).
