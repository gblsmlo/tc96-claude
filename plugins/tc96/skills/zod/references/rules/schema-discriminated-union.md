---
id: ZOD-SCHEMA-02
title: Use z.discriminatedUnion for tagged unions
since: "4.0"
docs:
  - https://zod.dev/api#discriminated-unions
---

# Use z.discriminatedUnion for tagged unions

When every option of a union is an object with a literal tag field (`type`, `kind`, `status`),
`z.discriminatedUnion(key, options)` reads the tag and validates only the matching option.
`z.union()` tries the options in order. When nothing matches, a plain union reports one
`invalid_union` issue at the root with the errors of every branch nested inside, which is hard to
show to a user or log usefully. It also does more work on large unions.

## Bad

```ts
const cardSchema = z.object({ method: z.literal("card"), last4: z.string().length(4) });
const pixSchema = z.object({ method: z.literal("pix"), key: z.string() });
const paymentSchema = z.union([cardSchema, pixSchema]);

const r = paymentSchema.safeParse({ method: "pix" });
// r.error.issues: [{ code: "invalid_union", path: [], message: "Invalid input",
//   errors: [[...card issues...], [{ path: ["key"], ... }]] }]
```

The real problem (missing `key`) is buried inside nested branch errors at path `[]`.

## Good

```ts
const cardSchema = z.object({ method: z.literal("card"), last4: z.string().length(4) });
const pixSchema = z.object({ method: z.literal("pix"), key: z.string() });
const paymentSchema = z.discriminatedUnion("method", [cardSchema, pixSchema]);

const r = paymentSchema.safeParse({ method: "pix" });
// r.error.issues: [{ code: "invalid_type", path: ["key"],
//   message: "Invalid input: expected string, received undefined" }]

const unknownTag = paymentSchema.safeParse({ method: "boleto" });
// [{ code: "invalid_union", path: ["method"],
//   message: "Invalid discriminator value. Expected 'card' | 'pix'" }]
```

The tag selects the branch, so errors point at the actual field, and a bad tag is reported on the tag.

## Notes

- Outputs above were produced with zod 4.6.7.
- Each option must be an object schema whose discriminator is a literal, enum, `null` or
  `undefined`.
- The inferred type is the same as for `z.union`, so narrowing on `payment.method` works either way.
- `z.union` is still the right tool when the options do not share a tag (for example `z.string()` or `z.number()`).
