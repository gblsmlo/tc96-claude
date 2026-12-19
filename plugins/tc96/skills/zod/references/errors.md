---
description: The ZodError and issue shapes, what triggers each issue code, and mapping issues to HTTP responses and form fields.
docs:
  - https://zod.dev/error-customization
  - https://zod.dev/error-formatting
  - https://zod.dev/basics
---

# Errors

Scope: what a failed parse returns in zod 4.6.7, and how to turn issues into API responses and form
errors. An issue is one entry of `error.issues`: one failed check at one path. All sample output
below was produced by running 4.6.7.

## ZodError

| Member | What it holds |
| --- | --- |
| `error instanceof z.ZodError` | `true` for errors from `.parse()` and the `error` of a failed `.safeParse()`. |
| `error.issues` | Array of issues, in the order the checks ran. |
| `error.message` | The issues serialized as pretty-printed JSON. |
| `error.name` | `"ZodError"` |

What may leave the process (responses, logs) and what must not: `rules/error-no-raw-input.md`.

## Issue shape

Every issue has these fields:

| Field | Type | Meaning |
| --- | --- | --- |
| `code` | string | The issue code. TypeScript narrows on it. |
| `path` | `PropertyKey[]` | Location of the bad value: object keys and array indexes, `[]` for the root. |
| `message` | string | Final message after the error-map chain ran. |
| `input` | unknown | The bad value. Only present when you parse with `{ reportInput: true }`. |

How to branch and assert on code and path instead of message text: `rules/error-branch-on-code.md`.

## Issue codes: what triggers them

From `$ZodIssue` in `zod/v4/core/errors.d.ts`, with triggers run on 4.6.7:

| Code | Example trigger | Extra fields |
| --- | --- | --- |
| `invalid_type` | `z.string()` gets `5`; `z.int()` gets `3.5` (`expected: "int"`); `z.number()` gets `NaN`; a required key is missing | `expected` |
| `too_small` | `.min(8)` on a 3-char string; `.length(3)` sets `exact: true` | `origin`, `minimum`, `inclusive?`, `exact?` |
| `too_big` | `z.array(...).max(2)` with 3 items; `z.int32()` with `2 ** 31` | `origin`, `maximum`, `inclusive?`, `exact?` |
| `invalid_format` | `z.email()`, `z.iso.date()`, `.regex()`, `.startsWith()`; `format` names which one | `format`, `pattern?` |
| `not_multiple_of` | `z.number().multipleOf(5)` gets `7` | `divisor` |
| `unrecognized_keys` | `z.strictObject({ a })` gets `{ a, b }`; `keys: ["b"]` | `keys` |
| `invalid_union` | no option matched, or more than one matched in `z.xor`; `errors` holds one issue list per option | `errors`, `discriminator?`, `options?` |
| `invalid_key` | a `z.record(z.string().min(3), ...)` key `"ab"`; a `z.map` key failure comes back as the inner issue at path `[key]` | `origin`, `issues` |
| `invalid_element` | declared for `z.map` / `z.set` values, but 4.6.7 returns the inner issue instead (map: path `[key]`; set: the set's own path) | `origin`, `key`, `issues` |
| `invalid_value` | `z.enum`, `z.literal`, `z.stringbool()` with `"maybe"` | `values` |
| `custom` | `.refine()`, `.superRefine()`, `z.custom()`; `params` carries data passed in the refine options | `params?` |

Which checks still run after one fails, and how to stop them: `rules/refine-abort.md`.

```ts
const signupSchema = z.object({
  email: z.email(),
  age: z.int().min(18),
  tags: z.array(z.string()).max(2),
});
const result = signupSchema.safeParse({ email: "x", age: 3.5, tags: ["a", "b", "c"] });
if (!result.success) {
  for (const issue of result.error.issues) {
    if (issue.code === "too_big") console.log(issue.path, issue.maximum);
  }
}
```

Raw `result.error.issues` from that call (the long `pattern` value shortened):

```json
[
  { "origin": "string", "code": "invalid_format", "format": "email", "pattern": "/^(?:...)$/",
    "path": ["email"], "message": "Invalid email address" },
  { "expected": "int", "format": "safeint", "code": "invalid_type",
    "path": ["age"], "message": "Invalid input: expected int, received number" },
  { "origin": "array", "code": "too_big", "maximum": 2, "inclusive": true,
    "path": ["tags"], "message": "Too big: expected array to have <=2 items" }
]
```

## Customizing messages

The `error` param, its function form and the five precedence levels:
`rules/error-custom-messages.md`. Cross-field checks that set the issue `path`, and the `when`
option: `rules/refine-cross-field.md`.

## Formatting helpers

How to pick `z.flattenError`, `z.treeifyError` or `z.prettifyError`, with their output:
`rules/error-formatting.md`. What the rule does not show: `z.treeifyError` puts array issues under
`items`, a sparse array, so an index with no issue is `null` in JSON:

```json
{ "errors": [],
  "properties": {
    "lines": { "errors": [], "items": [null,
      { "errors": [], "properties": { "qty": { "errors": ["Too small: expected number to be >0"] } } }] } } }
```

`z.prettifyError` writes array paths as `lines[1].qty`.

## Mapping to HTTP responses

The status code is the HTTP contract's decision (the `http-contract` skill); the body shape is below.
Return paths and messages, never the `ZodError` itself.

```ts
type FieldError = { field: string; code: string; message: string };

function toFieldErrors(error: z.ZodError): FieldError[] {
  return error.issues.map((issue) => ({
    field: issue.path.map(String).join("."),
    code: issue.code,
    message: issue.message,
  }));
}

const createInvoiceSchema = z.object({ customerId: z.uuid(), amountCents: z.int().positive() });
declare const body: unknown;
declare const status: number; // set by the HTTP contract
declare function reply(status: number, payload: unknown): void;

const parsed = createInvoiceSchema.safeParse(body);
if (!parsed.success) reply(status, { errors: toFieldErrors(parsed.error) });
```

An issue at `["lines", 1, "qty"]` gives `field: "lines.1.qty"`.

## Mapping to form fields

Which helper fits a flat form and which a nested one: `rules/error-formatting.md`. For field
arrays, key each message by the field name the form library expects: React Hook Form takes
dots (`lines.0.sku`, `../../react-hook-form/references/rules/err-server-error-setError.md`), TanStack Form takes
brackets (`lines[0].sku`, `../../tanstack-form/references/rules/submit-server-errors.md`). Errors not tied to a field are the issues whose
`path` is `[]`; `z.flattenError` puts them in `formErrors`.

## Locales

How to load a locale and where it sits in the precedence: `rules/error-localization.md`. In 4.6.7,
`z.locales` (and `"zod/locales"`) holds `pt`, `ptBR`, `es`, `fr`, `de`, `it`, `ja`, `zhCN` and about
50 more.
