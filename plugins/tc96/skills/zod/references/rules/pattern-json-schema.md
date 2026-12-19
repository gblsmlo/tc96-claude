---
id: ZOD-PATTERN-04
title: Export JSON Schema with z.toJSONSchema and pick io and target on purpose
since: "4.0"
docs:
  - https://zod.dev/json-schema
---

# Export JSON Schema with z.toJSONSchema and pick io and target on purpose

`z.toJSONSchema(schema, options)` turns a Zod schema into JSON Schema for OpenAPI docs, form
generators or LLM tool definitions. By default it describes the **output** type, targets
draft 2020-12, and throws on anything JSON Schema cannot express, such as `z.date()`, `bigint`
or a `.transform()`. A request-body schema exported as output also marks defaulted fields as
required and forbids extra keys, which is wrong for what clients send.

## Bad

```ts
const createInvoiceSchema = z.object({
  customerId: z.uuid(),
  dueDate: z.date(),                 // not representable: throws
  currency: z.enum(["usd", "eur"]).default("usd"),
});

const spec = z.toJSONSchema(createInvoiceSchema); // Error: Date cannot be represented in JSON Schema
```

Export fails, and once the date is fixed `currency` would still be listed as required.

## Good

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

## Notes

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
