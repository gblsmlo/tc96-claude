---
id: ZOD-REFINE-01
title: Never throw inside refine, superRefine or transform
since: "4.0"
docs:
  - https://zod.dev/api#refinements
---

# Never throw inside refine, superRefine or transform

Zod does not catch errors thrown from your callbacks. A `throw` inside `.refine()`,
`.superRefine()` or `.transform()` escapes `safeParse()` as an exception, so the caller's
`if (!result.success)` branch never runs and the request fails with a 500 instead of a 400.
Report failures through Zod: return a falsy value from `.refine()`, or add an issue through `ctx`.

## Bad

```ts
const invoiceNumberSchema = z.string().refine((value) => {
  if (!value.startsWith("INV-")) throw new Error("Invalid invoice number");
  return true;
});

const centsSchema = z.string().transform((value) => {
  const n = Number(value);
  if (!Number.isInteger(n)) throw new Error("Not an integer amount");
  return n;
});

declare const body: unknown;
const result = invoiceNumberSchema.safeParse(body); // throws "Invalid invoice number" for "ABC-1"
```

Run against zod 4.6.7, `invoiceNumber.safeParse("ABC-1")` and `centsSchema.safeParse("1.5")` both throw
the plain `Error`; neither returns `{ success: false }`.

## Good

```ts
const invoiceNumber = z
  .string()
  .refine((value) => value.startsWith("INV-"), { error: "Invoice number must start with INV-" });

const centsSchema = z.string().transform((value, ctx) => {
  const n = Number(value);
  if (!Number.isInteger(n)) {
    ctx.addIssue({ code: "custom", message: "Amount must be a whole number of cents" });
    return z.NEVER;
  }
  return n;
});

type Cents = z.output<typeof centsSchema>; // number
```

Both now return `{ success: false, error }` with a `custom` issue, and `z.NEVER` stops the
transform without widening the output type.

## Notes

- The context object is `z.core.$RefinementCtx`. In 4.6.7 it has `ctx.addIssue(issue | string)`
  and the raw `ctx.issues` array. The docs show `ctx.addIssue` for `.superRefine()` and pushing to
  `ctx.issues` for transforms; both produce the same issue at runtime.
- `ctx.addIssue("message")` (a plain string) is accepted and becomes a `custom` issue.
- Wrap third-party calls that may throw (date parsers, `JSON.parse`) in `try/catch` inside the
  callback and convert the failure into an issue.
- An `async` refinement or transform changes the parse method: ZOD-PARSE-02
  (parse-async-schemas.md).
- `ZodError#addIssue()` (on the error object, not `ctx`) is deprecated; that is a different API.
