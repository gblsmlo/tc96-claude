---
id: ZOD-PARSE-03
title: Derive types from schemas with z.infer, z.input and z.output
since: "4.0"
docs:
  - https://zod.dev/basics#inferring-types
---

# Derive types from schemas with z.infer, z.input and z.output

A schema already describes the shape, so a hand-written interface next to it is a second copy that
drifts: a field gets added to one and not the other, and TypeScript stays silent because the
two are never compared. `z.infer<typeof S>` (same as `z.output`) gives the type after parsing;
`z.input<typeof S>` gives the type the schema accepts. They differ whenever the schema has a
`.transform()`, a `.default()`, or a `z.coerce` field.

## Bad

```ts
const invoiceSchema = z.object({
  id: z.uuid(),
  total: z.coerce.number(),
  status: z.enum(["draft", "sent", "paid"]).default("draft"),
});

interface InvoiceData {
  id: string;
  total: number;
  status: "draft" | "sent"; // drifted: "paid" missing
}

declare const raw: unknown;
// @ts-expect-error parse output has status "paid" too, which InvoiceData does not allow
const invoice: InvoiceData = invoiceSchema.parse(raw);
```

The interface and the schema disagree; the mismatch shows up only where they meet, if at all.

## Good

```ts
const invoiceSchema = z.object({
  id: z.uuid(),
  total: z.coerce.number(),
  status: z.enum(["draft", "sent", "paid"]).default("draft"),
  issuedAt: z.iso.date().transform((s) => new Date(s)),
});

export type Invoice = z.infer<typeof invoiceSchema>;
// { id: string; total: number; status: "draft" | "sent" | "paid"; issuedAt: Date }

export type InvoiceInput = z.input<typeof invoiceSchema>;
// { id: string; total: unknown; status?: "draft" | "sent" | "paid" | undefined; issuedAt: string }
```

One source of truth; the input type documents what callers may send, the output type what code receives.

## Notes

Where input and output differ:

| Schema piece | `z.input` | `z.output` / `z.infer` |
| --- | --- | --- |
| `z.string().transform((s) => s.length)` | `string` | `number` |
| `z.string().default("x")` | `string \| undefined` (optional key) | `string` |
| `z.coerce.number()` | `unknown` | `number` |
| `z.stringbool()` | `string` | `boolean` |

- Use `z.input` for the type of a form's raw values or a client SDK's request payload, and
  `z.output` for what handlers and services receive.
- Name the schema in camelCase with a `Schema` suffix (`invoiceSchema`) and the type in PascalCase (`type Invoice`): values and types never clash, and a reader tells them apart at a glance.
