---
id: ZOD-PERF-02
title: Compose large objects by spreading shapes, not chaining .extend
since: "4.0"
docs:
  - https://zod.dev/api#extend
---

# Compose large objects by spreading shapes, not chaining .extend

`.extend()` is fine for one step, but its types are costly on large schemas. The Zod docs say
the cost grows quadratically when `.extend()` calls are chained, because of a TypeScript
limitation, and call spreading `.shape` into `z.object()` "more tsc-efficient". The runtime
result is the same; the difference is editor and `tsc` speed.

## Bad

```ts
const auditSchema = z.object({ createdAt: z.iso.datetime(), updatedAt: z.iso.datetime() });
const billingSchema = z.object({ vatId: z.string().optional(), currency: z.enum(["usd", "eur"]) });
const shippingSchema = z.object({ street: z.string(), city: z.string(), zip: z.string() });

const customerSchema = z
  .object({ id: z.uuid(), email: z.email() })
  .extend(auditSchema.shape)
  .extend(billingSchema.shape)
  .extend(shippingSchema.shape);
```

Each chained `.extend()` makes TypeScript recompute the growing shape type.

## Good

```ts
const auditSchema = z.object({ createdAt: z.iso.datetime(), updatedAt: z.iso.datetime() });
const billingSchema = z.object({ vatId: z.string().optional(), currency: z.enum(["usd", "eur"]) });
const shippingSchema = z.object({ street: z.string(), city: z.string(), zip: z.string() });

const customerSchema = z.object({
  id: z.uuid(),
  email: z.email(),
  ...auditSchema.shape,
  ...billingSchema.shape,
  ...shippingSchema.shape,
});
```

One object literal gives TypeScript one shape to compute, and the same code works in Zod Mini.

## Notes

- Spreading keeps only the fields: the result uses the strictness of the constructor you call.
  Use `z.strictObject({ ...A.shape })` or `z.looseObject(...)` when that matters.
- Later keys overwrite earlier ones, as with `.extend()`. Use `.safeExtend()` when an override
  must stay assignable to the original field.
