---
id: ZOD-PATTERN-02
title: Use z.codec for values that cross the wire in both directions
since: "4.1"
docs:
  - https://zod.dev/codecs
---

# Use z.codec for values that cross the wire in both directions

`.transform()` only runs one way: it turns wire data into domain data, and the reverse has to
be hand-written and kept in sync. `z.codec(wire, domain, { decode, encode })` defines both
directions next to each other. `schema.decode()` / `z.decode(schema, input)` go wire to domain,
`schema.encode()` / `z.encode(schema, value)` go back, and both check the data on each side.

## Bad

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

## Good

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

## Notes

- `.parse()` takes `unknown` and behaves like `.decode()`; `.decode()` and `.encode()` have typed
  inputs, so passing the wrong side is a compile error.
- Codecs nest inside objects and arrays; any plain `.transform()` in the tree makes `encode`
  throw a `$ZodEncodeError` (not a `ZodError`, so `safeEncode` does not catch it).
- `.default()`, `.prefault()` and `.catch()` apply only when decoding.
- Safe and async variants exist: `safeDecode`, `decodeAsync`, `safeEncode`, `encodeAsync`, ...
