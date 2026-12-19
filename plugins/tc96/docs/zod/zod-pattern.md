---
title: Zod pattern
kind: guide
description: "Zod patterns for branded ids, codecs, staged text parsing and JSON Schema export. Read when a value needs a brand, a two-way conversion, a staged parse or an export."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: ZOD-PATTERN
aliases: []
---

# Zod pattern

## Contents

- [ZOD-PATTERN-01 Brand ids and units that must not be mixed](#zod-pattern-01-brand-ids-and-units-that-must-not-be-mixed)
- [ZOD-PATTERN-02 Use z.codec for values that cross the wire in both directions](#zod-pattern-02-use-zcodec-for-values-that-cross-the-wire-in-both-directions)
- [ZOD-PATTERN-03 Parse text input in stages with .pipe](#zod-pattern-03-parse-text-input-in-stages-with-pipe)
- [ZOD-PATTERN-04 Export JSON Schema with z.toJSONSchema and pick io and target on purpose](#zod-pattern-04-export-json-schema-with-ztojsonschema-and-pick-io-and-target-on-purpose)

## ZOD-PATTERN-01 Brand ids and units that must not be mixed

- **`ZOD-PATTERN-01`** Brand ids and units that share a primitive and must not be swapped, with `.brand<"Name">()`.

Since: zod 4.0. Docs: https://zod.dev/api#branded-types

TypeScript types are structural, so an order id and a customer id that are both `string`
can be swapped without a compile error. `.brand<"Name">()` adds a type-only tag to the
schema's output, so only values that went through that schema (or an explicit cast) fit the
branded type. Use it for ids, money in minor units, and other values that share a primitive.

### Bad

```ts
const refundSchema = z.object({ orderId: z.uuid(), customerId: z.uuid(), amountCents: z.number().int() });
type Refund = z.infer<typeof refundSchema>;

declare function refundOrder(orderId: string, customerId: string): Promise<void>;
declare const r: Refund;

await refundOrder(r.customerId, r.orderId); // arguments swapped, still compiles
```

Both ids are plain `string`, so the swap ships and refunds the wrong order.

### Good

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

### Notes

- Branding is static only: `orderIdSchema.parse(x)` returns the same string, nothing is added at
  runtime, and JSON or JSON Schema output carries no trace of it.
- A plain string literal is not assignable to `OrderId`; get one by parsing, or cast in tests.
- By default only the output type is branded. Since 4.3 a second type argument sets the
  direction (`"in"`, `"out"`, `"inout"`): `.brand<"OrderId", "inout">()` also brands the input
  type. The docs say 4.2, but the published types first have it in 4.3.0.

## ZOD-PATTERN-02 Use z.codec for values that cross the wire in both directions

- **`ZOD-PATTERN-02`** Use `z.codec(wire, domain, { decode, encode })` for a value that crosses the wire in both directions, not a `.transform()` with a hand-written reverse.

Since: zod 4.1. Docs: https://zod.dev/codecs

`.transform()` only runs one way: it turns wire data into domain data, and the reverse has to
be hand-written and kept in sync. `z.codec(wire, domain, { decode, encode })` defines both
directions next to each other. `schema.decode()` / `z.decode(schema, input)` go wire to domain,
`schema.encode()` / `z.encode(schema, value)` go back, and both check the data on each side.

### Bad

```ts
const invoiceSchema = z.object({
  issuedAt: z.iso.datetime().transform((s) => new Date(s)),
  total: z.string().regex(/^\d+\.\d{2}$/).transform((s) => Math.round(Number(s) * 100)),
});
type Invoice = z.infer<typeof invoiceSchema>;

// The reverse is written by hand and can drift from the schema
function toWire(inv: Invoice) {
  return { issuedAt: inv.issuedAt.toISOString(), total: String(inv.total / 100) };
}
```

`toWire` turns 1230 cents into "12.3", which the schema itself rejects; and
`invoiceSchema.encode(...)` throws "Encountered unidirectional transform during encode".

### Good

```ts
const isoDateSchema = z.codec(z.iso.datetime(), z.date(), {
  decode: (s) => new Date(s),
  encode: (d) => d.toISOString(),
});
const centsSchema = z.codec(z.string().regex(/^\d+\.\d{2}$/), z.number().int().nonnegative(), {
  decode: (s) => Math.round(Number(s) * 100),
  encode: (c) => (c / 100).toFixed(2),
});
const invoiceSchema = z.object({ issuedAt: isoDateSchema, total: centsSchema });

const inv = invoiceSchema.decode({ issuedAt: "2026-03-01T10:00:00Z", total: "12.30" });
const wire = z.encode(invoiceSchema, inv); // { issuedAt: "2026-03-01T10:00:00.000Z", total: "12.30" }
```

Both directions live in the schema, and each side is validated.

### Notes

- `.parse()` takes `unknown` and behaves like `.decode()`; `.decode()` and `.encode()` have typed
  inputs, so passing the wrong side is a compile error.
- Codecs nest inside objects and arrays; any plain `.transform()` in the tree makes `encode`
  throw a `$ZodEncodeError` (not a `ZodError`, so `safeEncode` does not catch it).
- `.default()`, `.prefault()` and `.catch()` apply only when decoding.
- Safe and async variants exist: `safeDecode`, `decodeAsync`, `safeEncode`, `encodeAsync`, ...

## ZOD-PATTERN-03 Parse text input in stages with .pipe

- **`ZOD-PATTERN-03`** Parse text input in stages with `.pipe()`: clean it, check its format, convert it, then check the converted value; never jump straight to `z.coerce.number()`.

Since: zod 4.0. Docs: https://zod.dev/api#pipes

Query strings, form fields and env vars arrive as text. `.pipe()` feeds the output of one
schema into the next, so each stage can do one job: clean the text, check its format, convert
it, then check the converted value. Jumping straight to `z.coerce.number()` skips the format
stage. What blank text becomes then, and why to check text before coercing: ZOD-SCHEMA-03.

### Bad

```ts
const listQuerySchema = z.object({
  page: z.coerce.number().int().min(0),
  pageSize: z.coerce.number().int().max(100),
});

// ?page=&pageSize=%20  ->  { page: 0, pageSize: 0 }
listQuerySchema.parse({ page: "", pageSize: " " });
```

Blank values pass instead of being reported as missing or malformed.

### Good

```ts
const intParamSchema = z
  .string()
  .trim()
  .regex(/^\d+$/, "Must be a whole number")
  .transform(Number)
  .pipe(z.number().int());

const listQuerySchema = z.object({
  page: intParamSchema.pipe(z.number().min(1)).default(1),
  pageSize: intParamSchema.pipe(z.number().min(1).max(100)).default(20),
});

listQuerySchema.parse({ page: "2" });          // { page: 2, pageSize: 20 }
listQuerySchema.safeParse({ page: " " });      // fails: "Must be a whole number"
```

Each stage reports its own error, and only well-formed text reaches the number checks.

### Notes

- `.transform(fn)` is shorthand for piping into `z.transform(fn)`. A pipe with a transform is
  one-way; use a codec (ZOD-PATTERN-02) when you also need to serialize back.
- `z.coerce` is still fine for trusted input where blank is impossible.

## ZOD-PATTERN-04 Export JSON Schema with z.toJSONSchema and pick io and target on purpose

- **`ZOD-PATTERN-04`** Export JSON Schema with `z.toJSONSchema` and always set `io` and `target` on purpose.

Since: zod 4.0. Docs: https://zod.dev/json-schema

`z.toJSONSchema(schema, options)` turns a Zod schema into JSON Schema for OpenAPI docs, form
generators or LLM tool definitions. By default it describes the **output** type, targets
draft 2020-12, and throws on anything JSON Schema cannot express, such as `z.date()`, `bigint`
or a `.transform()`. A request-body schema exported as output also marks defaulted fields as
required and forbids extra keys, which is wrong for what clients send.

### Bad

```ts
const createInvoiceSchema = z.object({
  customerId: z.uuid(),
  dueDate: z.date(),                 // not representable: throws
  currency: z.enum(["usd", "eur"]).default("usd"),
});

const spec = z.toJSONSchema(createInvoiceSchema); // Error: Date cannot be represented in JSON Schema
```

Export fails, and once the date is fixed `currency` would still be listed as required.

### Good

```ts
const isoDateSchema = z.codec(z.iso.date(), z.date(), {
  decode: (s) => new Date(s),
  encode: (d) => d.toISOString().slice(0, 10),
});
const createInvoiceSchema = z.object({
  customerId: z.uuid(),
  dueDate: isoDateSchema,
  currency: z.enum(["usd", "eur"]).default("usd"),
});

// What clients send: dueDate is a date string, currency is optional
const requestBody = z.toJSONSchema(createInvoiceSchema, { io: "input", target: "openapi-3.0" });
```

The input side of the codec is a plain string, and `io: "input"` matches what callers send.

### Notes

Options, confirmed on 4.6.7:

| Option | Default | Values |
|---|---|---|
| `target` | `"draft-2020-12"` | `"draft-07"`, `"draft-04"`, `"openapi-3.0"` (`nullable: true` instead of a type array) |
| `io` | `"output"` | `"input"`: defaulted keys become optional, no `additionalProperties: false` |
| `unrepresentable` | `"throw"` | `"any"`: dates, bigints and transforms become `{}` |
| `cycles` | `"ref"` | `"throw"` |
| `reused` | `"inline"` | `"ref"` moves reused schemas to `$defs` |
| `override` | none | callback that edits `ctx.jsonSchema` per node |

- A `.transform()` throws with `io: "output"`; with `io: "input"` only the input side is emitted.
  A pipe such as `z.string().transform(Number).pipe(z.number())` emits `{ type: "number" }` as
  output and `{ type: "string" }` as input.
- `unrepresentable: "any"` hides the problem as `{}`; prefer wire-friendly schemas or codecs.
