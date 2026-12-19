---
id: ZOD-PATTERN-01
title: Brand ids and units that must not be mixed
since: "4.0"
docs:
  - https://zod.dev/api#branded-types
---

# Brand ids and units that must not be mixed

TypeScript types are structural, so an order id and a customer id that are both `string`
can be swapped without a compile error. `.brand<"Name">()` adds a type-only tag to the
schema's output, so only values that went through that schema (or an explicit cast) fit the
branded type. Use it for ids, money in minor units, and other values that share a primitive.

## Bad

```ts
const refundSchema = z.object({ orderId: z.uuid(), customerId: z.uuid(), amountCents: z.number().int() });
type Refund = z.infer<typeof refundSchema>;

declare function refundOrder(orderId: string, customerId: string): Promise<void>;
declare const r: Refund;

await refundOrder(r.customerId, r.orderId); // arguments swapped, still compiles
```

Both ids are plain `string`, so the swap ships and refunds the wrong order.

## Good

```ts
const orderIdSchema = z.uuid().brand<"OrderId">();
const customerIdSchema = z.uuid().brand<"CustomerId">();
type OrderId = z.infer<typeof orderIdSchema>;
type CustomerId = z.infer<typeof customerIdSchema>;

const refundSchema = z.object({ orderId: orderIdSchema, customerId: customerIdSchema, amountCents: z.number().int() });

declare function refundOrder(orderId: OrderId, customerId: CustomerId): Promise<void>;
declare const r: z.infer<typeof refundSchema>;

await refundOrder(r.orderId, r.customerId);
// @ts-expect-error a CustomerId is not an OrderId
await refundOrder(r.customerId, r.orderId);
```

The brands make the swap a compile error at the call site.

## Notes

- Branding is static only: `orderIdSchema.parse(x)` returns the same string, nothing is added at
  runtime, and JSON or JSON Schema output carries no trace of it.
- A plain string literal is not assignable to `OrderId`; get one by parsing, or cast in tests.
- By default only the output type is branded. Since 4.3 a second type argument sets the
  direction (`"in"`, `"out"`, `"inout"`): `.brand<"OrderId", "inout">()` also brands the input
  type. The docs say 4.2, but the published types first have it in 4.3.0.
