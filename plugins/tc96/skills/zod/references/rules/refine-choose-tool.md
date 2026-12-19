---
id: ZOD-REFINE-02
title: Pick refine, transform, pipe, overwrite or preprocess by what you need
since: "4.0"
docs:
  - https://zod.dev/api#transforms
  - https://zod.dev/packages/mini
  - https://zod.dev/codecs
---

# Pick refine, transform, pipe, overwrite or preprocess by what you need

Zod has several ways to run your own code during a parse, and they differ in whether they change
the type and when they run. Using `.transform()` for a pure check hides the schema from
`z.toJSONSchema()` and makes the output type harder to read; using `.refine()` to "fix" a value
does nothing, because its return value is only treated as pass/fail.

| Need | Use | Output type | Notes |
| --- | --- | --- | --- |
| Check a condition, keep the value | `.refine(fn, params)` | unchanged | Falsy return = one `custom` issue |
| Several issues or non-`custom` codes | `.superRefine((v, ctx) => …)` | unchanged | `ctx.addIssue(...)` per problem |
| Normalize a value, same type (trim, round) | `.overwrite(fn)` | unchanged | Runs in order with other checks; still JSON-Schema friendly |
| Turn the value into another type | `.transform(fn)` | `fn`'s return | Not representable in JSON Schema |
| Validate the transformed value | `.transform(fn).pipe(schema)` | `schema`'s output | Second stage reports its own issues |
| Clean raw input before the type check | `z.preprocess(fn, schema)` | `schema`'s output | `fn` gets `unknown` |

## Bad

```ts
// refine's return value is not used as the new value: the string stays untrimmed.
const usernameSchema = z.string().refine((s) => s.trim());

// transform for a same-type change: works, but the schema is no longer describable.
const skuSchema = z.string().transform((s) => s.toUpperCase());
```

`usernameSchema.parse("  ana  ")` returns `"  ana  "` unchanged, and `z.toJSONSchema(skuSchema)` throws
"Transforms cannot be represented in JSON Schema".

## Good

```ts
const usernameSchema = z.string().overwrite((s) => s.trim()).min(3);

const skuSchema = z.string().toUpperCase().regex(/^[A-Z]{3}-\d{4}$/); // "abc-1234" -> "ABC-1234"

const tagListSchema = z
  .string()
  .transform((s) => s.split(","))
  .pipe(z.array(z.string().min(1)).max(5));

const pageSizeSchema = z.preprocess(
  (v) => (typeof v === "string" ? Number(v) : v),
  z.number().int().min(1).max(100),
);

type TagList = z.output<typeof tagListSchema>; // string[]
```

Each callback does one job: `overwrite` keeps the type, `transform` + `pipe` changes it and
validates the result, `preprocess` adapts untyped query-string input.

## Notes

- `.overwrite()` runs as a check, in the order written: `z.string().overwrite(trim).min(1)` rejects
  `"   "`. `.trim()`, `.toLowerCase()` and `.toUpperCase()` on strings are built-in overwrites (listed as "mutations" on the zod/mini docs page).
- `.overwrite()` is not on the main `/api` page in the docs; its signature is confirmed in the
  4.6.7 `.d.ts`: `overwrite(fn: (x: output) => output): this`.
- For two-way conversions (parse and serialize), use a codec instead of a transform (`pattern-codec.md`).
- For coercing primitives from strings, `z.coerce.number()` is shorter than `z.preprocess`.
