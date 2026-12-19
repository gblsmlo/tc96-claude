---
id: ZOD-MIGRATE-06
title: Re-check code that relied on Zod 3 parsing defaults
since: "4.0"
docs:
  - https://zod.dev/v4/changelog
---

# Re-check code that relied on Zod 3 parsing defaults

Some Zod 4 changes keep the same code compiling but change what `parse` returns or accepts.
These pass type checks and only show up as different data or new rejections in production.
Each row below was confirmed by parsing the same input with `"zod/v3"` and `"zod"` 4.6.7.

| Change | Zod 3 | Zod 4.6.7 |
|---|---|---|
| `z.number()` with `Infinity` | accepted | rejected, `invalid_type` |
| `z.number().int()` with `2 ** 60` | accepted | rejected: only safe integers |
| `z.string().default("x").optional()` on `{}` | `{}` | `{ a: "x" }` |
| `z.object({ meta: z.unknown() })` on `{}` (same for `z.any()`) | accepted, key optional in type | key required in type from 4.0; rejected at parse time from 4.4 (4.0 to 4.3 still accept `{}`) |
| `.default(v)` on `undefined` | `v` is parsed through the schema | `v` is not parsed. What to use instead: ZOD-SCHEMA-05 (schema-optional-default.md) |
| `z.uuid()` / `.uuid()` with wrong variant bits | accepted | rejected (see ZOD-MIGRATE-01 (migrate-string-formats.md)) |
| `z.record(valueSchema)` | ok | removed from the types (compile error); 4.6.7 still accepts it at runtime, keys as `string` |

## Bad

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

## Good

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

## Notes

- `z.record` with one argument: pass the key schema, `z.record(z.string(), valueSchema)`.
- All the Bad forms behave as in the Zod 3 column in a file that imports `"zod/v3"`.
