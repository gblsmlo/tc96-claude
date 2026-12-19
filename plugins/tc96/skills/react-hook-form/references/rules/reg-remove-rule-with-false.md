---
id: RHF-REG-04
title: Turn a rule off on re-registration with false, not undefined
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/register
---

# Turn a rule off on re-registration with false, not undefined

Calling `register` again on a name merges the new options into the old ones.
`undefined` and `{}` merge as "no change", so a rule registered before stays
on. A field whose rules depend on a condition keeps the strictest version it
ever had.

## Bad

```tsx
function CompanyField({ isCompany }: { isCompany: boolean }) {
  const { register } = useFormContext<{ taxId: string }>();
  return <input {...register("taxId", { required: isCompany ? "Tax id is required" : undefined })} />;
}
```

After `isCompany` goes back to `false`, `required` is still on.

## Good

```tsx
function CompanyField({ isCompany }: { isCompany: boolean }) {
  const { register } = useFormContext<{ taxId: string }>();
  return <input {...register("taxId", { required: isCompany ? "Tax id is required" : false })} />;
}
```

## Notes

- Applies to `register` rules only, so to forms without a resolver
  (`val-no-rules-with-resolver.md`). With a resolver the condition lives in
  the schema (`state-condition-in-schema.md`).
