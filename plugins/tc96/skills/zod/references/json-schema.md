---
description: "Converting between Zod and JSON Schema: z.toJSONSchema options, what cannot be represented, z.fromJSONSchema."
docs:
  - https://zod.dev/json-schema
---

# JSON Schema

Scope: converting between Zod and JSON Schema in zod 4.6.7 with `z.toJSONSchema` and
`z.fromJSONSchema`. Sample output was produced by running 4.6.7. How to attach the metadata that
the conversion copies: `metadata.md § Metadata APIs`.

## z.toJSONSchema

Call `z.toJSONSchema(schema, options)` or `schema.toJSONSchema(options)`. The defaults and values
of `target`, `io`, `unrepresentable`, `cycles`, `reused` and `override`, and which `io` and
`target` to pick for request and response bodies: `rules/pattern-json-schema.md`. This table adds
what the rule does not say:

| Option | Detail |
| --- | --- |
| `target` | `"openapi-3.0"` emits no `$schema`. |
| `unrepresentable` | Since 4.5 it also takes a function that returns a schema, `"any"` or `"throw"`. |
| `cycles` | With `"ref"`, a recursive schema refers to the root as `"#"`. |
| `reused` | With `"ref"`, a schema used more than once goes to `$defs` as `__schema0`, ... unless it has an `id`. |
| `override` | `(ctx) => void`: edit `ctx.jsonSchema` in place; `ctx.zodSchema` and `ctx.path` tell you where you are. |
| `metadata` | The registry to read metadata from, default `z.globalRegistry`. Pass `z.registry()` to drop it. |
| `uri` | `(id) => string`. Only when converting a whole registry; builds `$id` and external `$ref`. |

Metadata keys are copied into the output, and a schema with an `id` goes into `$defs` and is
referenced with `$ref`.

```ts
const moneySchema = z
  .object({ amount: z.int().nonnegative(), currency: z.enum(["BRL", "USD"]) })
  .meta({ id: "Money", title: "Money" });

const invoiceSchema = z
  .object({
    id: z.uuid().describe("Invoice id"),
    total: moneySchema,
    status: z.enum(["draft", "sent", "paid"]).default("draft"),
    note: z.string().max(200).nullable(),
  })
  .meta({ title: "Invoice" });

const jsonSchema = z.toJSONSchema(invoiceSchema);
```

Output (the long uuid `pattern` shortened):

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "type": "object",
  "properties": {
    "id": { "type": "string", "format": "uuid", "pattern": "^(...)$", "description": "Invoice id" },
    "total": { "$ref": "#/$defs/Money" },
    "status": { "default": "draft", "type": "string", "enum": ["draft", "sent", "paid"] },
    "note": { "anyOf": [{ "type": "string", "maxLength": 200 }, { "type": "null" }] }
  },
  "required": ["id", "total", "status", "note"],
  "additionalProperties": false,
  "title": "Invoice",
  "$defs": {
    "Money": {
      "type": "object",
      "properties": {
        "amount": { "type": "integer", "minimum": 0, "maximum": 9007199254740991 },
        "currency": { "type": "string", "enum": ["BRL", "USD"] }
      },
      "required": ["amount", "currency"],
      "additionalProperties": false,
      "title": "Money"
    }
  }
}
```

The same `note` field with other targets:

```json
{ "draft-07":    { "type": ["string", "null"] },
  "openapi-3.0": { "nullable": true, "type": "string" } }
```

## Handling unrepresentable types

```ts
const auditEntrySchema = z.object({ at: z.date(), actor: z.string() });

// Bad: throws "Date cannot be represented in JSON Schema"
// z.toJSONSchema(auditEntrySchema);

const schema = z.toJSONSchema(auditEntrySchema, {
  unrepresentable: (ctx) =>
    ctx.zodSchema._zod.def.type === "date" ? { type: "string", format: "date-time" } : undefined,
});
```

`override` reaches the same result: use `unrepresentable: "any"` and set `ctx.jsonSchema.type` and
`format` when `ctx.zodSchema._zod.def.type === "date"`.

## Converting a registry

Passing a registry returns `{ schemas: { [id]: JSONSchema } }`. Schemas without an `id` are skipped.

```ts
const api = z.registry<{ id: string }>();
const userSchema = z.object({ id: z.string() });
const orderSchema = z.object({ user: userSchema });
api.add(userSchema, { id: "User" });
api.add(orderSchema, { id: "Order" });

const { schemas } = z.toJSONSchema(api, { uri: (id) => `https://example.com/${id}.json` });
// schemas.Order.properties.user is { $ref: "https://example.com/User.json" }
```

Two different schemas with the same `id` in one conversion throw `Duplicate schema id "..."`.
In 4.6.7 the error comes at conversion time, not when `.meta({ id })` is called.

## What cannot be represented

| Zod type | Default behaviour |
| --- | --- |
| `z.date()`, `z.bigint()`, `z.int64()`, `z.uint64()`, `z.symbol()` | Throws |
| `z.undefined()`, `z.void()`, `z.nan()` | Throws |
| `z.map()`, `z.set()` | Throws |
| `z.custom()` | Throws |
| `.transform()` (output side) | Throws ("Transforms cannot be represented") |
| `.refine()` / `.superRefine()` | Silently dropped: the output has only the base type |
| `z.stringbool()` | `{ type: "boolean" }` for output, `{ type: "string" }` for input |
| `z.file()` | `{ type: "string", format: "binary", contentEncoding: "binary" }` |
| `z.templateLiteral()` | `{ type: "string", pattern: ... }` |
| `z.strictObject` / `z.looseObject` | `additionalProperties: false` / `additionalProperties: {}` |
| `z.tuple()` | `prefixItems` plus `items: false` and min/max items |

## z.fromJSONSchema

Exists since 4.2. The docs call it experimental and outside the stable API; the 4.6.7 types call it
"semi-experimental". Expect its output to change between releases, and do not use it on untrusted
schemas without testing.

```ts
const lineItemSchema = z.fromJSONSchema({
  type: "object",
  properties: { sku: { type: "string" }, qty: { type: "integer", minimum: 1 } },
  required: ["qty"],
});

lineItemSchema.safeParse({ qty: 2 }).success;        // true
lineItemSchema.safeParse({ qty: 0 }).success;        // false
lineItemSchema.safeParse({ qty: 1, x: 1 }).success;  // true: extra keys pass, as in JSON Schema
```

Caveats seen in 4.6.7:

| Caveat | Detail |
| --- | --- |
| Return type | `z.ZodType` with no static shape, so `z.infer` gives `unknown`. Write the Zod schema by hand when you need types. |
| Extra keys | Objects without `additionalProperties: false` accept unknown keys. |
| Status | Experimental per docs; pin the zod version if you depend on its output. |
