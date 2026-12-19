---
id: ZOD-ARCH-01
title: Keep one schema per contract and derive types from it
since: "4.0"
docs:
  - https://zod.dev/basics#inferring-types
---

# Keep one schema per contract and derive types from it

A request or response shape crosses two programs: the API that parses it and the client that
builds it. When each side writes its own copy of the schema, the copies drift and the client
sends what the server rejects. Put each schema next to the boundary that parses it, share request
and response schemas from one module or package used by both sides, and derive every type and
variant from that one schema. Why a type is derived and never hand-written, and which of
`z.input` / `z.output` to use: ZOD-PARSE-03 (parse-infer-types.md).

## Bad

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

## Good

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

## Notes

In a tc96 project, the kinds of schema and where each lives are Schema First's
([../../../../docs/schema-first/README.md](../../../../docs/schema-first/README.md) § 2,
`SCH-01`, `SCH-04`); this rule is how Zod meets them. Without capability packages, a layout
that works:

```text
packages/contracts/   request/response schemas shared by client and server (no server-only code)
apps/api/src/orders/  orders.route.ts parses with contracts + server-only schemas (env, DB rows)
apps/web/src/forms/   form schemas that extend contract schemas with UI-only fields
```

- Keep server-only schemas (env vars, database rows) out of the shared package so the client
  bundle does not pull them in.
