---
id: RHF-VAL-04
aliases: [RHF-STEP-02]
title: Derive the form's type from the schema; compose step schemas, never redeclare
since: "7.0"
docs:
  - https://react-hook-form.com/ts
---

# Derive the form's type from the schema; compose step schemas, never redeclare

A form type written by hand next to its schema is a second copy that drifts:
a field added to one and not the other compiles, and the resolver rejects or
drops it at runtime. Take the type from the schema
([`ZOD-PARSE-03`](../../../../docs/zod/zod-parse.md)). The same holds for a
wizard (`RHF-STEP-02`): the full schema is the composition of the step
schemas, not a third declaration.

## Bad

```tsx
const addressSchema = z.object({ street: z.string().min(1), city: z.string().min(1) });

interface AddressForm {
  street: string;
  city: string;
  zip: string; // not in the schema
}

function AddressFields() {
  const { register } = useForm<AddressForm>({ defaultValues: { street: "", city: "", zip: "" } });
  return <input {...register("zip")} />;
}
```

The form collects `zip`; the server parses `addressSchema`, which strips it.

## Good

```tsx
const addressSchema = z.object({ street: z.string().min(1), city: z.string().min(1) });
type Address = z.input<typeof addressSchema>;

const contactSchema = z.object({ name: z.string().min(1), email: z.email() });
const checkoutSchema = z.object({ ...contactSchema.shape, ...addressSchema.shape });
type Checkout = z.output<typeof checkoutSchema>;

function AddressFields() {
  const { register } = useForm<Address>({
    resolver: zodResolver(addressSchema),
    defaultValues: { street: "", city: "" },
  });
  return <input {...register("city")} />;
}
```

## Notes

- Composing with `.shape` spreads: [`ZOD-PERF-02`](../../../../docs/zod/zod-perf.md).
- A cross-step rule is a `.refine()` on the composed schema, not on a step.
