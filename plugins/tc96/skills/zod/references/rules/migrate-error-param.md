---
id: ZOD-MIGRATE-03
title: Replace the Zod 3 message keys with error
since: "4.0"
docs:
  - https://zod.dev/v4/changelog
---

# Replace the Zod 3 message keys with error

Zod 4 merged the Zod 3 message keys into the single `error` param. The removed keys fail to
compile, and if the error is silenced, Zod ignores them at runtime and users get the default
message. Replace each key as below. Precedence and the function form of `error`:
`error-custom-messages.md`.

| Zod 3 | Zod 4 |
| --- | --- |
| `required_error: "…"` | `error: (iss) => (iss.input === undefined ? "…" : undefined)` |
| `invalid_type_error: "…"` | `error: (iss) => (iss.code === "invalid_type" ? "…" : undefined)` |
| `errorMap: (iss, ctx) => ({ message })` | `error: (iss) => "…"`; a plain string is enough |
| `message: "…"` | `error: "…"`; `message` still works but is deprecated |
| `z.setErrorMap(map)` | `z.config({ customError: map })`; `z.setErrorMap` and `z.getErrorMap` remain, deprecated |

## Bad

```ts
const amountSchema = z.number({
  // @ts-expect-error required_error was removed in Zod 4
  required_error: "Amount is required",
  invalid_type_error: "Amount must be a number",
});
const quantitySchema = z.number({
  // @ts-expect-error errorMap was renamed to error
  errorMap: () => ({ message: "Quantity must be a number" }),
});
const skuSchema = z.string().min(3, { message: "SKU is too short" }); // deprecated
```

Run on 4.6.7, `amountSchema.parse(undefined)` reports "Invalid input: expected number, received
undefined", and `errorMap` is ignored the same way.

## Good

```ts
const amountSchema = z.number({
  error: (iss) => (iss.input === undefined ? "Amount is required" : "Amount must be a number"),
});
const quantitySchema = z.number({ error: "Quantity must be a number" });
const skuSchema = z.string().min(3, { error: "SKU is too short" });
```

One `error` covers the required and wrong-type cases that took two keys in Zod 3.

## Notes

- The Zod 3 keys are still correct in a file that imports `"zod/v3"`.
