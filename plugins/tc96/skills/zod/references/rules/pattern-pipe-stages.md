---
id: ZOD-PATTERN-03
title: Parse text input in stages with .pipe
since: "4.0"
docs:
  - https://zod.dev/api#pipes
---

# Parse text input in stages with .pipe

Query strings, form fields and env vars arrive as text. `.pipe()` feeds the output of one
schema into the next, so each stage can do one job: clean the text, check its format, convert
it, then check the converted value. Jumping straight to `z.coerce.number()` skips the format
stage. What blank text becomes then, and why to check text before coercing: ZOD-SCHEMA-03
(schema-coercion-pitfalls.md).

## Bad

```ts
const listQuerySchema = z.object({
  page: z.coerce.number().int().min(0),
  pageSize: z.coerce.number().int().max(100),
});

// ?page=&pageSize=%20  ->  { page: 0, pageSize: 0 }
listQuerySchema.parse({ page: "", pageSize: " " });
```

Blank values pass instead of being reported as missing or malformed.

## Good

```ts
const intParamSchema = z
  .string()
  .trim()
  .regex(/^\d+$/, "Must be a whole number")
  .transform(Number)
  .pipe(z.number().int());

const listQuerySchema = z.object({
  page: intParamSchema.pipe(z.number().min(1)).default(1),
  pageSize: intParamSchema.pipe(z.number().min(1).max(100)).default(20),
});

listQuerySchema.parse({ page: "2" });          // { page: 2, pageSize: 20 }
listQuerySchema.safeParse({ page: " " });      // fails: "Must be a whole number"
```

Each stage reports its own error, and only well-formed text reaches the number checks.

## Notes

- `.transform(fn)` is shorthand for piping into `z.transform(fn)`. A pipe with a transform is
  one-way; use a codec (ZOD-PATTERN-02 (pattern-codec.md)) when you also need to serialize back.
- `z.coerce` is still fine for trusted input where blank is impossible.
