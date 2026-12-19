---
id: ZOD-MIGRATE-02
title: Use z.enum for TypeScript enums and read values from .enum
since: "4.0"
docs:
  - https://zod.dev/api#enums
---

# Use z.enum for TypeScript enums and read values from .enum

In Zod 4, `z.enum()` accepts a string tuple, a TypeScript `enum`, or a const object, so
`z.nativeEnum()` is deprecated. The Zod 3 accessors `.Enum` and `.Values` were removed;
`.enum` is the one accessor left, and `.options` still lists the values.

## Bad

```ts
enum Plan { Free = "free", Pro = "pro" }
const planSchema = z.nativeEnum(Plan); // deprecated, still works

const invoiceStatusSchema = z.enum(["draft", "sent", "paid"]);
// @ts-expect-error .Enum was removed in Zod 4
const paid = invoiceStatusSchema.Enum.paid;
// @ts-expect-error .Values was removed in Zod 4
const sent = invoiceStatusSchema.Values.sent;
```

`.Enum` and `.Values` are `undefined` at runtime and fail to compile.

## Good

```ts
enum Plan { Free = "free", Pro = "pro" }
const planSchema = z.enum(Plan);

const currency = { Usd: "usd", Eur: "eur" } as const;
const currencySchema = z.enum(currency);

const invoiceStatusSchema = z.enum(["draft", "sent", "paid"]);
const paid = invoiceStatusSchema.enum.paid;   // "paid"
const all = invoiceStatusSchema.options;      // ["draft", "sent", "paid"]
```

One function covers all three enum shapes, and `.enum` works on each.

## Notes

- A string array stored in a variable infers as `string`; pass it inline or add `as const`.
- `z.nativeEnum` and `.Enum` / `.Values` are still correct in a file that imports `"zod/v3"`.
