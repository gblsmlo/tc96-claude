---
id: ZOD-ARCH-02
title: Evolve shared schemas additively and version breaking changes
since: "4.0"
docs:
  - https://zod.dev/api#objects
---

# Evolve shared schemas additively and version breaking changes

A schema that parses data from other systems (webhooks, mobile clients, stored JSON) is a
contract with every producer that already exists. Tightening it in place, by adding a
required field or narrowing a type, makes `parse` reject messages that were valid yesterday.
Add new fields as optional or defaulted, and put breaking changes in a new, versioned schema.

## Bad

```ts
// v1 accepted { event, orderId, amount }. Edited in place:
const orderWebhookSchema = z.object({
  event: z.literal("order.paid"),
  orderId: z.string(),
  amountCents: z.number().int(), // renamed from `amount` and now required
  currency: z.enum(["usd", "eur"]), // new required field
});

// An old sender's payload now fails
orderWebhookSchema.safeParse({ event: "order.paid", orderId: "o_1", amount: 1250 }).success; // false
```

Every producer still on the old shape breaks at once.

## Good

```ts
const orderWebhookV1Schema = z.object({
  version: z.literal(1).default(1),
  event: z.literal("order.paid"),
  orderId: z.string(),
  amount: z.number().int(),
  currency: z.enum(["usd", "eur"]).default("usd"), // added later: defaulted, so old payloads pass
});

const orderWebhookV2Schema = z.object({
  version: z.literal(2),
  event: z.literal("order.paid"),
  orderId: z.string(),
  amountCents: z.number().int(),
  currency: z.enum(["usd", "eur"]),
});

export const orderWebhookSchema = z.union([orderWebhookV2Schema, orderWebhookV1Schema]);
```

Old payloads keep parsing as V1, new senders opt into V2, and handlers branch on `version`.

## Notes

- Safe in place: adding an optional or defaulted field, widening an enum or union that you
  parse (not one you send), relaxing a check. Breaking: new required fields, renames,
  narrower types, stricter checks, switching `z.object` to `z.strictObject`.
- V1's `version` is `.default(1)` because old payloads have no `version` key; such a payload
  still parses as V1 (confirmed on 4.6.7, with `z.union` and with `z.discriminatedUnion("version", ...)`).
- Keep V1 until no producer sends it, then delete it in one change.
