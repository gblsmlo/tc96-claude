---
title: Zod architecture
kind: guide
description: "Where Zod schemas live, how shared ones derive and how they change once in use. Read when deciding where a schema file lives or changing a schema that clients or stored data use."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: ZOD-ARCH
rules: [SCH]
aliases: []
---

# Zod architecture

## Contents

- [ZOD-ARCH-01 Keep one schema per contract and derive types from it](#zod-arch-01-keep-one-schema-per-contract-and-derive-types-from-it)
- [ZOD-ARCH-02 Evolve shared schemas additively and version breaking changes](#zod-arch-02-evolve-shared-schemas-additively-and-version-breaking-changes)

## ZOD-ARCH-01 Keep one schema per contract and derive types from it

- **`ZOD-ARCH-01`** `SCH-04` in Zod: derive every variant of a shared schema with `pick`, `omit`, `partial` or `extend` and every type with `z.infer` or `z.input`, never a second `z.object` of the same shape; where the schema lives is `SCH-01`.

Since: zod 4.0. Docs: https://zod.dev/basics#inferring-types

A request or response shape crosses two programs: the API that parses it and the client that
builds it. When each side writes its own copy of the schema, the copies drift and the client
sends what the server rejects. The kinds of schema and where each lives are `SCH-01`; the
derivation below is how Zod meets `SCH-04`. Why a type is derived and never hand-written, and
which of `z.input` / `z.output` to use: `ZOD-PARSE-03`.

### Bad

```ts
// apps/api/src/customers.ts
const customerSchema = z.object({ id: z.uuid(), email: z.email(), phone: z.string().nullable() });

// apps/web/src/customer-form.ts: a copy made months ago
const customerFormSchema = z.object({ id: z.uuid(), email: z.email(), phone: z.string().optional() });

declare const formValues: unknown;
const sent = customerFormSchema.parse(formValues); // { phone: undefined } passes here
customerSchema.safeParse(sent).success;            // false on the server: phone must be string or null
```

The two copies disagree, and nothing compares them.

### Good

```ts
// contracts/customer.ts: imported by the API handler and the web client
export const customerSchema = z.object({
  id: z.uuid(),
  email: z.email(),
  phone: z.string().nullable(),
});
export type Customer = z.infer<typeof customerSchema>;          // what parse returns
export type CustomerInput = z.input<typeof customerSchema>;     // what callers may send

export const updateCustomerSchema = customerSchema.omit({ id: true }).partial();
export type UpdateCustomer = z.infer<typeof updateCustomerSchema>;
```

One schema is the single source; types and variants are derived from it.

### Notes

In a tc96 project, the kinds of schema and where each lives are Schema First's
([../schema-first/README.md](../../foundations/schema-first.md) § 2,
`SCH-01`, `SCH-04`); this rule is how Zod meets them. Without capability packages, a layout
that works:

```text
packages/contracts/   request/response schemas shared by client and server (no server-only code)
apps/api/src/orders/  orders.route.ts parses with contracts + server-only schemas (env, DB rows)
apps/web/src/forms/   form schemas that extend contract schemas with UI-only fields
```

- Keep server-only schemas (env vars, database rows) out of the shared package so the client
  bundle does not pull them in.

## ZOD-ARCH-02 Evolve shared schemas additively and version breaking changes

- **`ZOD-ARCH-02`** `SCH-10` in Zod: add a field to a schema in use as `.optional()` or `.default()`, and ship a breaking change as a new, versioned schema while the old one keeps parsing.

Since: zod 4.0. Docs: https://zod.dev/api#objects

A schema that parses data from other systems (webhooks, mobile clients, stored JSON) is a
contract with every producer that already exists. Tightening it in place, by adding a
required field or narrowing a type, makes `parse` reject messages that were valid yesterday.
Add new fields as optional or defaulted, and put breaking changes in a new, versioned schema.

### Bad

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

### Good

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

### Notes

- Safe in place: adding an optional or defaulted field, widening an enum or union that you
  parse (not one you send), relaxing a check. Breaking: new required fields, renames,
  narrower types, stricter checks, switching `z.object` to `z.strictObject`.
- V1's `version` is `.default(1)` because old payloads have no `version` key; such a payload
  still parses as V1 (confirmed on 4.6.7, with `z.union` and with `z.discriminatedUnion("version", ...)`).
- Keep V1 until no producer sends it, then delete it in one change.
