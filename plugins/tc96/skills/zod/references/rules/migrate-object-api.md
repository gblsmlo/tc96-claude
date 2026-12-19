---
id: ZOD-MIGRATE-04
title: Move off the removed and deprecated object APIs
since: "4.0"
docs:
  - https://zod.dev/api#objects
  - https://zod.dev/blog/zod-4-5
---

# Move off the removed and deprecated object APIs

Several Zod 3 object helpers changed in Zod 4. `.merge()` and `.passthrough()` are deprecated,
`.deepPartial()` is no longer a method, and `ZodError.errors` was removed in favour of
`.issues`. Code that still uses the removed members fails to compile, and code that reads
`err.errors` at runtime gets `undefined`.

## Bad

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

## Good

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

## Notes

- Strictness differs: `A.extend(...)` keeps A's unknown-key mode, `A.merge(B)` takes B's
  (confirmed on 4.6.7), and `z.object({ ...A.shape })` uses whichever constructor you call.
- In 4.6.7 only `.passthrough()` carries `@deprecated`. `.strict()` and `.loose()` are not
  deprecated; their docs comment suggests `z.strictObject` / `z.looseObject` instead. The
  changelog lists `.strict()` as deprecated too; we follow the installed types.
- `z.deepPartial()` came back in 4.5 as a function. On 4.0 to
  4.4 there is no built-in deep partial.
- `.merge()`, `.passthrough()`, `.deepPartial()` and `err.errors` are still correct in a file
  that imports `"zod/v3"`.
