---
id: ZOD-ERROR-01
title: Customize messages with the error param
since: "4.0"
docs:
  - https://zod.dev/error-customization#the-error-param
  - https://zod.dev/v4/changelog
---

# Customize messages with the error param

Set every custom message with the `error` param. It takes a string, or a function that receives
the issue and returns a string, `{ message }`, or `undefined` to pass the issue to the next level.
A schema-level `error` also answers for that schema's checks that have no message of their own, so
a plain string there hides which check failed. Use the function form and branch on the issue when
the required, wrong-type and check cases need different text. The Zod 3 keys (`required_error`,
`invalid_type_error`, `errorMap`, `message`) and what replaces them: `migrate-error-param.md`.

## Bad

```ts
const quantitySchema = z.int({ error: "Quantity must be a whole number" }).positive();

quantitySchema.safeParse(0);   // "quantitySchema must be a whole number": the .positive() failure
quantitySchema.safeParse("x", { error: () => "Enter a quantity" }); // per-parse text is ignored
```

Run on 4.6.7, both calls report the schema-level string: it covers `.positive()`, and it outranks
the per-parse `error`.

## Good

```ts
const quantity = z
  .int({
    error: (iss) => (iss.input === undefined ? "Quantity is required" : "Quantity must be a whole number"),
  })
  .positive("Quantity must be at least 1");

const notesSchema = z.string().max(500, { error: "Notes are too long" });
```

Run on 4.6.7: `undefined` gives "Quantity is required", `1.5` gives "Quantity must be a whole
number", `0` gives "Quantity must be at least 1". The check keeps its own text because the
check level wins.

The function receives `code`, `input`, `path` (on nested values), `inst` (the schema or check
that raised the issue) and `schema` (the schema that owns it), plus the code's extra fields
(`minimum`, `expected`, ...). `iss.input` is there even when `reportInput` is off.

## Precedence

First match wins. Returning `undefined` from a function passes to the next level.

| Level | Where | Example |
| --- | --- | --- |
| 1. Check | on one check | `z.string().min(3, { error: "…" })` or `.min(3, "…")` |
| 2. Schema | on the schema | `z.number({ error: "…" })` |
| 3. Per parse | parse options | `schema.safeParse(data, { error: (iss) => "…" })` |
| 4. Global | `z.config({ customError })` | `z.config({ customError: (iss) => "…" })` |
| 5. Locale | `z.config({ localeError })` | `z.config(z.locales.en())` |

```ts
const ageSchema = z.number({ error: "schema-level" });
ageSchema.safeParse("x", { error: () => "per-parse" }); // message: "schema-level"

z.config({ customError: (iss) => (iss.code === "invalid_type" ? "Wrong type" : undefined) });
z.number().safeParse("x"); // message: "Wrong type"
z.number().safeParse("x", { error: () => undefined }); // falls through: "Wrong type"
```

All three results above were confirmed by running them on 4.6.7.

## Notes

- Zod 3 gave a per-parse error map priority over the schema; Zod 4 reverses that.
- A schema-level `error` wins over a global `customError` for the schema's checks too:
  with `customError` handling `too_small`, `z.string({ error: "X" }).min(3).safeParse("a")` still
  reports "X" (confirmed on 4.6.7).
- Messages for a whole language come from a locale, not from `error` on every field:
  `error-localization.md`.
