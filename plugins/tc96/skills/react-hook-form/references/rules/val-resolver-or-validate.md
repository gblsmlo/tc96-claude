---
id: RHF-VAL-01
title: Use either a resolver or the form-level validate option, never both
since: "7.72"
docs:
  - https://react-hook-form.com/docs/useform#validate
---

# Use either a resolver or the form-level validate option, never both

`useForm({ validate })` (7.72.0) checks the whole form without a schema.
The docs state it does not run when a `resolver` is set. Writing both raises
no error: the `validate` function is silently ignored.

## Bad

```tsx
const transferSchema = z.object({ from: z.string(), to: z.string() });

function TransferForm() {
  const { register } = useForm({
    resolver: zodResolver(transferSchema),
    validate: ({ formValues }) => formValues.from !== formValues.to || "Pick two different accounts",
    defaultValues: { from: "", to: "" },
  });
  return <input {...register("from")} />;
}
```

## Good

```tsx
const transferSchema = z
  .object({ from: z.string(), to: z.string() })
  .refine((t) => t.from !== t.to, { error: "Pick two different accounts", path: ["to"] });

function TransferForm() {
  const { register } = useForm({ resolver: zodResolver(transferSchema), defaultValues: { from: "", to: "" } });
  return <input {...register("from")} />;
}
```

## Notes

- With no schema in the project, the form-level `validate` is the place for
  a whole-form rule; its string result lands in `errors.form`.
- How to write the cross-field refine: `val-cross-field-refine.md`.
