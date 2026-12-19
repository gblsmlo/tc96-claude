---
title: Zod migrate
kind: guide
description: "What changed from Zod 3 to Zod 4 and what to replace or re-check. Read when a file moves from Zod 3 to Zod 4 or shows a Zod 3 sign."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: ZOD-MIGRATE
aliases: []
---

# Zod migrate

## Contents

- [ZOD-MIGRATE-01 Use top-level string format schemas](#zod-migrate-01-use-top-level-string-format-schemas)
- [ZOD-MIGRATE-02 Use z.enum for TypeScript enums and read values from .enum](#zod-migrate-02-use-zenum-for-typescript-enums-and-read-values-from-enum)
- [ZOD-MIGRATE-03 Replace the Zod 3 message keys with error](#zod-migrate-03-replace-the-zod-3-message-keys-with-error)
- [ZOD-MIGRATE-04 Move off the removed and deprecated object APIs](#zod-migrate-04-move-off-the-removed-and-deprecated-object-apis)
- [ZOD-MIGRATE-05 Define validated functions with z.function({ input, output })](#zod-migrate-05-define-validated-functions-with-zfunction-input-output-)
- [ZOD-MIGRATE-06 Re-check code that relied on Zod 3 parsing defaults](#zod-migrate-06-re-check-code-that-relied-on-zod-3-parsing-defaults)
- [Which Zod an import path selects](#which-zod-an-import-path-selects)

## ZOD-MIGRATE-01 Use top-level string format schemas

- **`ZOD-MIGRATE-01`** Use the top-level format schemas (`z.email()`, `z.uuid()`, `z.url()`, `z.iso.datetime()`), not the method forms on `z.string()`.

Since: zod 4.0. Docs: https://zod.dev/api#string-formats

Zod 4 moved string formats to their own functions: `z.email()`, `z.uuid()`, `z.url()`,
`z.ipv4()`, `z.iso.datetime()` and so on. The method forms on `z.string()` still run but are
marked `@deprecated`, and a few (such as `.ip()`) are gone. `z.uuid()` also got stricter, so
ids that passed in Zod 3 can now fail.

### Bad

```ts
const signupSchema = z.object({
  email: z.string().email(),           // deprecated
  accountId: z.string().uuid(),        // deprecated
  website: z.string().url(),           // deprecated
  createdAt: z.string().datetime(),    // deprecated
  // @ts-expect-error .ip() was removed in Zod 4
  lastLoginIp: z.string().ip(),
});
```

Deprecated methods keep working today but trigger editor warnings; `.ip()` no longer compiles.

### Good

```ts
const signupSchema = z.object({
  email: z.email(),
  accountId: z.uuid(),
  website: z.url(),
  createdAt: z.iso.datetime(),
  lastLoginIp: z.union([z.ipv4(), z.ipv6()]),
});
```

Each format is its own schema, so the intent is clear and the API is the one Zod keeps.

### Notes

- `z.uuid()` follows RFC 9562/4122: the variant bits must be `10`. Run on 4.6.7,
  `00000000-0000-0000-0000-000000000001` fails `z.uuid()` but passes `z.guid()` and Zod 3's
  `z.string().uuid()`. Use `z.guid()` for ids from systems that do not generate real UUIDs
  (test fixtures, legacy databases).
- `z.iso.datetime()` rejects offsets and local times by default; pass `{ offset: true }` or
  `{ local: true }` to allow them.
- The method forms are still correct in a file that imports `"zod/v3"`.

## ZOD-MIGRATE-02 Use z.enum for TypeScript enums and read values from .enum

- **`ZOD-MIGRATE-02`** Use `z.enum()` for a TypeScript enum and read values from `.enum`, never `z.nativeEnum()`, `.Enum` or `.Values`.

Since: zod 4.0. Docs: https://zod.dev/api#enums

In Zod 4, `z.enum()` accepts a string tuple, a TypeScript `enum`, or a const object, so
`z.nativeEnum()` is deprecated. The Zod 3 accessors `.Enum` and `.Values` were removed;
`.enum` is the one accessor left, and `.options` still lists the values.

### Bad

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

### Good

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

### Notes

- A string array stored in a variable infers as `string`; pass it inline or add `as const`.
- `z.nativeEnum` and `.Enum` / `.Values` are still correct in a file that imports `"zod/v3"`.

## ZOD-MIGRATE-03 Replace the Zod 3 message keys with error

- **`ZOD-MIGRATE-03`** Replace the Zod 3 message keys (`required_error`, `invalid_type_error`, `errorMap`, `message`, `z.setErrorMap`) with `error` and `z.config({ customError })`.

Since: zod 4.0. Docs: https://zod.dev/v4/changelog

Zod 4 merged the Zod 3 message keys into the single `error` param. The removed keys fail to
compile, and if the error is silenced, Zod ignores them at runtime and users get the default
message. Replace each key as below. Precedence and the function form of `error`:
ZOD-ERROR-01.

| Zod 3 | Zod 4 |
| --- | --- |
| `required_error: "…"` | `error: (iss) => (iss.input === undefined ? "…" : undefined)` |
| `invalid_type_error: "…"` | `error: (iss) => (iss.code === "invalid_type" ? "…" : undefined)` |
| `errorMap: (iss, ctx) => ({ message })` | `error: (iss) => "…"`; a plain string is enough |
| `message: "…"` | `error: "…"`; `message` still works but is deprecated |
| `z.setErrorMap(map)` | `z.config({ customError: map })`; `z.setErrorMap` and `z.getErrorMap` remain, deprecated |

### Bad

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

### Good

```ts
const amountSchema = z.number({
  error: (iss) => (iss.input === undefined ? "Amount is required" : "Amount must be a number"),
});
const quantitySchema = z.number({ error: "Quantity must be a number" });
const skuSchema = z.string().min(3, { error: "SKU is too short" });
```

One `error` covers the required and wrong-type cases that took two keys in Zod 3.

### Notes

- The Zod 3 keys are still correct in a file that imports `"zod/v3"`.

## ZOD-MIGRATE-04 Move off the removed and deprecated object APIs

- **`ZOD-MIGRATE-04`** Replace the removed and deprecated object APIs: `.merge()`, `.passthrough()`, `.deepPartial()` and `ZodError.errors`.

Since: zod 4.0. Docs: https://zod.dev/api#objects, https://zod.dev/blog/zod-4-5

Several Zod 3 object helpers changed in Zod 4. `.merge()` and `.passthrough()` are deprecated,
`.deepPartial()` is no longer a method, and `ZodError.errors` was removed in favour of
`.issues`. Code that still uses the removed members fails to compile, and code that reads
`err.errors` at runtime gets `undefined`.

### Bad

```ts
const addressSchema = z.object({ street: z.string(), city: z.string() });
const customerSchema = z.object({ name: z.string() }).merge(addressSchema); // deprecated
const customerInputSchema = customerSchema.passthrough();                   // deprecated
// @ts-expect-error .deepPartial() is no longer a method
const customerPatchSchema = customerSchema.deepPartial();

declare const err: z.ZodError;
// @ts-expect-error ZodError.errors was removed; use .issues
console.log(err.errors.length);
```

`err.errors` is `undefined` at runtime, so `.length` throws.

### Good

```ts
const addressSchema = z.object({ street: z.string(), city: z.string() });
const customerSchema = addressSchema.extend({ name: z.string() });
const customerInputSchema = z.looseObject(customerSchema.shape);
const customerStrictSchema = z.strictObject(customerSchema.shape);
const customerPatchSchema = z.deepPartial(customerSchema); // functional form, zod 4.5+

declare const err: z.ZodError;
console.log(err.issues.length);
```

`.extend()` and the object constructors are the supported way to build object variants.

### Notes

- Strictness differs: `A.extend(...)` keeps A's unknown-key mode, `A.merge(B)` takes B's
  (confirmed on 4.6.7), and `z.object({ ...A.shape })` uses whichever constructor you call.
- In 4.6.7 only `.passthrough()` carries `@deprecated`. `.strict()` and `.loose()` are not
  deprecated; their docs comment suggests `z.strictObject` / `z.looseObject` instead. The
  changelog lists `.strict()` as deprecated too; we follow the installed types.
- `z.deepPartial()` came back in 4.5 as a function. On 4.0 to
  4.4 there is no built-in deep partial.
- `.merge()`, `.passthrough()`, `.deepPartial()` and `err.errors` are still correct in a file
  that imports `"zod/v3"`.

## ZOD-MIGRATE-05 Define validated functions with z.function({ input, output })

- **`ZOD-MIGRATE-05`** Define a validated function with `z.function({ input, output })` and wrap it with `.implement()` or `.implementAsync()`, never with `.args()` and `.returns()`.

Since: zod 4.0. Docs: https://zod.dev/api#functions

Zod 4 changed `z.function()`: the argument and return schemas are passed up front as
`{ input, output }`, and the Zod 3 builder methods `.args()` and `.returns()` are gone.
`.implement()` wraps a sync function and `.implementAsync()` wraps an async one; both check
the arguments and the return value and throw a `ZodError` when either is wrong.

### Bad

```ts
const formatCents = z
  .function()
  // @ts-expect-error .args() / .returns() do not exist in Zod 4
  .args(z.number().int())
  .returns(z.string())
  .implement((cents: number) => (cents / 100).toFixed(2));
```

The builder chain does not compile against `"zod"` 4.

### Good

```ts
declare function lookupRate(code: string): Promise<number>;

const formatCents = z
  .function({ input: [z.number().int()], output: z.string() })
  .implement((cents) => (cents / 100).toFixed(2));

const getRate = z
  .function({ input: [z.string().length(3)], output: z.number().positive() })
  .implementAsync(async (code) => lookupRate(code));
```

Parameter types are inferred from `input`, and the async version checks the resolved value.

### Notes

- If `output` is left out, only the arguments are checked.
- The 4.0 changelog says `z.function()` is no longer a schema. In 4.6.7 it is again: it
  returns a `ZodFunction` that extends `ZodType`, and `z.object({ onSave: z.function() })`
  accepts a function and rejects a number (confirmed by running). The docs now call these
  "function schemas".
- `.args()` / `.returns()` are still correct in a file that imports `"zod/v3"`.

## ZOD-MIGRATE-06 Re-check code that relied on Zod 3 parsing defaults

- **`ZOD-MIGRATE-06`** After an upgrade from Zod 3, re-check every place that relied on its parsing defaults (the rows of the table below), because the code still compiles and the data changes.

Since: zod 4.0. Docs: https://zod.dev/v4/changelog

Some Zod 4 changes keep the same code compiling but change what `parse` returns or accepts.
These pass type checks and only show up as different data or new rejections in production.
Each row below was confirmed by parsing the same input with `"zod/v3"` and `"zod"` 4.6.7.

| Change | Zod 3 | Zod 4.6.7 |
|---|---|---|
| `z.number()` with `Infinity` | accepted | rejected, `invalid_type` |
| `z.number().int()` with `2 ** 60` | accepted | rejected: only safe integers |
| `z.string().default("x").optional()` on `{}` | `{}` | `{ a: "x" }` |
| `z.object({ meta: z.unknown() })` on `{}` (same for `z.any()`) | accepted, key optional in type | key required in type from 4.0; rejected at parse time from 4.4 (4.0 to 4.3 still accept `{}`) |
| `.default(v)` on `undefined` | `v` is parsed through the schema | `v` is not parsed. What to use instead: ZOD-SCHEMA-05 |
| `z.uuid()` / `.uuid()` with wrong variant bits | accepted | rejected (see ZOD-MIGRATE-01) |
| `z.record(valueSchema)` | ok | removed from the types (compile error); 4.6.7 still accepts it at runtime, keys as `string` |

### Bad

```ts
const uploadSettingsSchema = z.object({
  theme: z.enum(["light", "dark"]).default("light").optional(), // now fills "light"
  maxBytes: z.number(),                    // a stored Infinity now fails
  extra: z.unknown(),                      // now required
  length: z.string().transform((s) => s.length).default(0), // 0 skips the transform
});
type UploadSettings = z.infer<typeof uploadSettingsSchema>;
// @ts-expect-error `extra` is a required key in Zod 4
const s: UploadSettings = { maxBytes: 10, length: 0 };
// @ts-expect-error single-argument z.record no longer type-checks
const labelsSchema = z.record(z.string());
```

Code written for Zod 3 gets defaults it did not expect and rejects data it used to accept.

### Good

```ts
const uploadSettingsSchema = z.object({
  theme: z.enum(["light", "dark"]).optional(), // undefined stays undefined
  maxBytes: z.number().nullable(),             // null means "no limit"
  extra: z.unknown().optional(),
  length: z.string().transform((s) => s.length).prefault(""),
});
type UploadSettings = z.infer<typeof uploadSettingsSchema>;
const s: UploadSettings = { maxBytes: null, length: 0 };
const labelsSchema = z.record(z.string(), z.string());
```

Each field now says what it means under Zod 4 instead of leaning on old defaults.

### Notes

- `z.record` with one argument: pass the key schema, `z.record(z.string(), valueSchema)`.
- All the Bad forms behave as in the Zod 3 column in a file that imports `"zod/v3"`.

## Which Zod an import path selects

Source: https://zod.dev/v4/versioning. The `exports` map of the published package decides what each import gives:

| Import | zod 3.24 and earlier | zod 3.25.x | zod 4.x |
| --- | --- | --- | --- |
| `"zod"` | Zod 3 | Zod 3 | Zod 4 |
| `"zod/v3"` | not exported | Zod 3 | Zod 3 |
| `"zod/v4"` | not exported | Zod 4 | Zod 4 |
| `"zod/mini"` | not exported | not exported | Zod 4 Mini |
| `"zod/v4/core"` | not exported | Zod 4 core | Zod 4 core |

- A file's API is the one its import selects. A bare `"zod"` takes the major of the installed package.
- A Zod 3 schema nested in a Zod 4 schema, or the reverse, throws "expected a Zod schema" at parse time.
