---
title: Zod refine
kind: guide
description: "How custom checks run in a Zod schema: refine, superRefine, transform, cross-field checks and abort. Read when a schema checks a value with your own code."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: ZOD-REFINE
aliases: []
---

# Zod refine

## Contents

- [ZOD-REFINE-01 Never throw inside refine, superRefine or transform](#zod-refine-01-never-throw-inside-refine-superrefine-or-transform)
- [ZOD-REFINE-02 Pick refine, transform, pipe, overwrite or preprocess by what you need](#zod-refine-02-pick-refine-transform-pipe-overwrite-or-preprocess-by-what-you-need)
- [ZOD-REFINE-03 Put cross-field checks on the object and set the issue path](#zod-refine-03-put-cross-field-checks-on-the-object-and-set-the-issue-path)
- [ZOD-REFINE-04 Use abort to stop later checks when they would only add noise](#zod-refine-04-use-abort-to-stop-later-checks-when-they-would-only-add-noise)

## ZOD-REFINE-01 Never throw inside refine, superRefine or transform

- **`ZOD-REFINE-01`** Never throw inside `.refine()`, `.superRefine()` or `.transform()`; return a falsy value or add an issue through `ctx`.

Since: zod 4.0. Docs: https://zod.dev/api#refinements

Zod does not catch errors thrown from your callbacks. A `throw` inside `.refine()`,
`.superRefine()` or `.transform()` escapes `safeParse()` as an exception, so the caller's
`if (!result.success)` branch never runs and the request fails with a 500 instead of a 400.
Report failures through Zod: return a falsy value from `.refine()`, or add an issue through `ctx`.

### Bad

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

### Good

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

### Notes

- The context object is `z.core.$RefinementCtx`. In 4.6.7 it has `ctx.addIssue(issue | string)`
  and the raw `ctx.issues` array. The docs show `ctx.addIssue` for `.superRefine()` and pushing to
  `ctx.issues` for transforms; both produce the same issue at runtime.
- `ctx.addIssue("message")` (a plain string) is accepted and becomes a `custom` issue.
- Wrap third-party calls that may throw (date parsers, `JSON.parse`) in `try/catch` inside the
  callback and convert the failure into an issue.
- An `async` refinement or transform changes the parse method: ZOD-PARSE-02.
- `ZodError#addIssue()` (on the error object, not `ctx`) is deprecated; that is a different API.

## ZOD-REFINE-02 Pick refine, transform, pipe, overwrite or preprocess by what you need

- **`ZOD-REFINE-02`** Pick the custom-code tool by what it needs: `.refine` or `.superRefine` to check, `.overwrite` to normalize to the same type, `.transform` to change the type, `z.preprocess` to clean raw input, `.pipe` to validate a transformed value; never `.transform` for a pure check or `.refine` to fix a value.

Since: zod 4.0. Docs: https://zod.dev/api#transforms, https://zod.dev/packages/mini, https://zod.dev/codecs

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

### Bad

```ts
// refine's return value is not used as the new value: the string stays untrimmed.
const usernameSchema = z.string().refine((s) => s.trim());

// transform for a same-type change: works, but the schema is no longer describable.
const skuSchema = z.string().transform((s) => s.toUpperCase());
```

`usernameSchema.parse("  ana  ")` returns `"  ana  "` unchanged, and `z.toJSONSchema(skuSchema)` throws
"Transforms cannot be represented in JSON Schema".

### Good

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

### Notes

- `.overwrite()` runs as a check, in the order written: `z.string().overwrite(trim).min(1)` rejects
  `"   "`. `.trim()`, `.toLowerCase()` and `.toUpperCase()` on strings are built-in overwrites (listed as "mutations" on the zod/mini docs page).
- `.overwrite()` is not on the main `/api` page in the docs; its signature is confirmed in the
  4.6.7 `.d.ts`: `overwrite(fn: (x: output) => output): this`.
- For two-way conversions (parse and serialize), use a codec instead of a transform (ZOD-PATTERN-02).
- For coercing primitives from strings, `z.coerce.number()` is shorter than `z.preprocess`.

## ZOD-REFINE-03 Put cross-field checks on the object and set the issue path

- **`ZOD-REFINE-03`** Put a rule that compares fields on the object that holds them, and always set `path` to the field the user must fix.

Since: zod 4.0. Docs: https://zod.dev/api#refine

A rule that compares two fields (password and confirmation, start and end date) can only run on the
object that holds both. Without a `path`, the issue lands on the object itself (`path: []`), so form
libraries show it nowhere or as a generic form error. Set `path` to the field the user must fix, and
use `.superRefine()` when one pass can find several problems.

### Bad

```ts
const signupSchema = z
  .object({ email: z.email(), password: z.string().min(8), confirm: z.string() })
  .refine((d) => d.password === d.confirm, "Passwords do not match");

declare const form: unknown;
const r = signupSchema.safeParse(form);
// issue.path is [] -> z.flattenError puts it in formErrors, not fieldErrors.confirm
```

The message is not attached to the `confirm` input, and a separate check on the `password` field
cannot see `confirm` at all.

### Good

```ts
const signupSchema = z
  .object({ email: z.email(), password: z.string().min(8), confirm: z.string() })
  .refine((d) => d.password === d.confirm, {
    error: "Passwords do not match",
    path: ["confirm"],
  });

const bookingSchema = z
  .object({ checkIn: z.iso.date(), checkOut: z.iso.date(), guests: z.number().int() })
  .superRefine((b, ctx) => {
    if (b.checkOut <= b.checkIn) {
      ctx.addIssue({ code: "custom", path: ["checkOut"], message: "Check-out must be after check-in" });
    }
    if (b.guests > 8) {
      ctx.addIssue({ code: "too_big", origin: "number", maximum: 8, path: ["guests"], message: "At most 8 guests" });
    }
  });
```

Each issue carries the field path, so `z.flattenError(err).fieldErrors.confirm` (or `.checkOut`,
`.guests`) holds the message.

### When the object-level check runs

Tested on 4.6.7 with the `signupSchema` schema above:

| Input | Object refine runs? | Issues returned |
| --- | --- | --- |
| `email: "nope"`, passwords differ | yes | `invalid_format` at `email`, `custom` at `confirm` |
| `email: 42`, passwords differ | no | only `invalid_type` at `email` |
| `confirm` missing | no | only `invalid_type` at `confirm` |

A field that fails a check such as `.min()` or a format leaves a continuable issue, and the object
refinement still runs. A field with the wrong type leaves an aborting issue, and the object
refinement is skipped, because the value it would receive does not match the type.

To run the comparison whenever the fields it reads are valid, pass `when`:

```ts
const baseSchema = z.object({ email: z.email(), password: z.string().min(8), confirm: z.string() });

const signupSchema = baseSchema.refine((d) => d.password === d.confirm, {
  error: "Passwords do not match",
  path: ["confirm"],
  when(payload) {
    return baseSchema.pick({ password: true, confirm: true }).safeParse(payload.value).success;
  },
});
```

With `when`, `{ email: 42, password: "abcdefgh", confirm: "x" }` reports both the `email` type
error and the password mismatch.

### Notes

- `when` receives the parse payload (`payload.value`, `payload.issues`) and must return a boolean.
  The docs call it a power-user option: if it returns `true` while the fields are the wrong type,
  your callback receives bad data and may throw.
- `.superRefine()` also accepts `{ when }` as its second argument.
- Zod 3 form: `.refine(fn, { message, path })`; `message` still works in v4 but is deprecated in
  favour of `error`.

## ZOD-REFINE-04 Use abort to stop later checks when they would only add noise

- **`ZOD-REFINE-04`** Mark the gate check with `abort: true` when the checks after it would only add noise or cost once it fails.

Since: zod 4.0. Docs: https://zod.dev/api#abort

By default every check on a schema runs, even after an earlier one failed, and all failures are
reported together. That is useful for password rules, but noisy (or wasteful) when a later check
only makes sense once an earlier one passed, such as an expensive lookup after a format check.
Mark the gate check with `abort: true` so Zod stops there.

### Bad

```ts
declare function isCouponActive(code: string): boolean;

const couponCode = z
  .string()
  .regex(/^[A-Z0-9]{8}$/, "Coupon codes are 8 letters or digits")
  .refine((code) => isCouponActive(code), "Coupon is not active");

// "abc" -> two issues: the format error and "Coupon is not active",
// and isCouponActive("abc") ran for a value that can never be a coupon.
```

The user sees a second, misleading message, and the lookup runs on input already known to be bad.

### Good

```ts
declare function isCouponActive(code: string): boolean;

const couponCode = z
  .string()
  .regex(/^[A-Z0-9]{8}$/, { error: "Coupon codes are 8 letters or digits", abort: true })
  .refine((code) => isCouponActive(code), "Coupon is not active");

const password = z
  .string()
  .min(10)
  .refine((s) => /\d/.test(s), "Add at least one digit")
  .refine((s) => /[A-Z]/.test(s), "Add at least one uppercase letter");
```

`couponCode` stops after the format error. `password` keeps the default and returns every rule the
password breaks in one response.

### Behaviour confirmed on 4.6.7

| Schema | Input | Issues |
| --- | --- | --- |
| `min(8)` + two refines, no `abort` | `"abc"` | `too_small`, `custom`, `custom` |
| `min(8, { abort: true })` + two refines | `"abc"` | `too_small` only |
| first refine `{ abort: true }` + second refine | `"abc"` | first `custom` only |
| any refine on `z.string()` | `5` | `invalid_type` only (type errors always abort) |

### Notes

- `abort` is accepted by built-in checks (`.min()`, `.regex()`, formats) and by `.refine()`; it
  is part of the shared check definition (`$ZodCheckDef.abort`) in the `.d.ts`.
- Inside `.superRefine()`, issues are continuable by default; add one with `continue: false` to
  stop later checks (confirmed: the next `.refine()` does not run).
- `abort` reaches further than the field: in
  `z.object({ a: z.string().min(3, { abort: true }) }).refine(...)`, a short `a` also skips the
  object-level refine. Use `when` (ZOD-REFINE-03) if that refine must still run.
