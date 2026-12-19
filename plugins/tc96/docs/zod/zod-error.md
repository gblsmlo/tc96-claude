---
title: Zod error
kind: guide
description: "How Zod messages and errors are set, shaped, localized, asserted on and kept free of raw input. Read when a schema sets a message or a ZodError becomes a response, a form error or a log line."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: ZOD-ERROR
aliases: []
---

# Zod error

## Contents

- [ZOD-ERROR-01 Customize messages with the error param](#zod-error-01-customize-messages-with-the-error-param)
- [ZOD-ERROR-02 Format errors with flattenError, treeifyError or prettifyError](#zod-error-02-format-errors-with-flattenerror-treeifyerror-or-prettifyerror)
- [ZOD-ERROR-03 Never expose or log raw input from validation errors](#zod-error-03-never-expose-or-log-raw-input-from-validation-errors)
- [ZOD-ERROR-04 Branch and assert on issue code and path, not message text](#zod-error-04-branch-and-assert-on-issue-code-and-path-not-message-text)
- [ZOD-ERROR-05 Localize messages with z.config and a built-in locale](#zod-error-05-localize-messages-with-zconfig-and-a-built-in-locale)

## ZOD-ERROR-01 Customize messages with the error param

- **`ZOD-ERROR-01`** Set every custom message with the `error` param (a string or a function of the issue), never with the Zod 3 keys.

Since: zod 4.0. Docs: https://zod.dev/error-customization#the-error-param, https://zod.dev/v4/changelog

Set every custom message with the `error` param. It takes a string, or a function that receives
the issue and returns a string, `{ message }`, or `undefined` to pass the issue to the next level.
A schema-level `error` also answers for that schema's checks that have no message of their own, so
a plain string there hides which check failed. Use the function form and branch on the issue when
the required, wrong-type and check cases need different text. The Zod 3 keys (`required_error`,
`invalid_type_error`, `errorMap`, `message`) and what replaces them: ZOD-MIGRATE-03.

### Bad

```ts
const quantitySchema = z.int({ error: "Quantity must be a whole number" }).positive();

quantitySchema.safeParse(0);   // "quantitySchema must be a whole number": the .positive() failure
quantitySchema.safeParse("x", { error: () => "Enter a quantity" }); // per-parse text is ignored
```

Run on 4.6.7, both calls report the schema-level string: it covers `.positive()`, and it outranks
the per-parse `error`.

### Good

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

### Precedence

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

### Notes

- Zod 3 gave a per-parse error map priority over the schema; Zod 4 reverses that.
- A schema-level `error` wins over a global `customError` for the schema's checks too:
  with `customError` handling `too_small`, `z.string({ error: "X" }).min(3).safeParse("a")` still
  reports "X" (confirmed on 4.6.7).
- Messages for a whole language come from a locale, not from `error` on every field:
  ZOD-ERROR-05.

## ZOD-ERROR-02 Format errors with flattenError, treeifyError or prettifyError

- **`ZOD-ERROR-02`** Shape a `ZodError` with `z.flattenError`, `z.treeifyError` or `z.prettifyError`, never with `.format()`, `.flatten()` or a hand-written reducer over `issues`.

Since: zod 4.0. Docs: https://zod.dev/error-formatting

A `ZodError` holds a flat `issues` array; most consumers want it shaped. Zod 4 ships three
top-level helpers for that. The `.format()` and `.flatten()` methods on `ZodError` are deprecated
in favour of these functions, and hand-written reducers over `issues` tend to drop nested paths.

| Helper | Shape | Use for |
| --- | --- | --- |
| `z.flattenError(err)` | `{ formErrors: string[], fieldErrors: { [key]: string[] } }` | One-level forms |
| `z.treeifyError(err)` | `{ errors: string[], properties?: {…}, items?: […] }` | Nested objects, arrays |
| `z.prettifyError(err)` | multi-line string | Logs, CLI output, dev tooling |

### Bad

```ts
declare const err: z.ZodError<{ email: string }>;

const legacy = err.format();   // @deprecated in 4.x: use z.treeifyError(err)
const legacyFlat = err.flatten(); // @deprecated: z.flattenError(err) gives the same shape

const byField: Record<string, string> = {};
for (const issue of err.issues) byField[String(issue.path[0])] = issue.message; // keeps last only
```

The reducer keeps one message per top-level key and loses where a nested error came from.

### Good

```ts
const orderSchema = z.object({
  sku: z.string().min(3),
  qty: z.number().int().positive(),
  shipTo: z.object({ zip: z.string().regex(/^\d{5}$/) }),
});

declare const body: unknown;
const r = orderSchema.safeParse(body);
if (!r.success) {
  const flat = z.flattenError(r.error);      // flat.fieldErrors.sku?.[0]
  const tree = z.treeifyError(r.error);      // tree.properties?.shipTo?.properties?.zip?.errors
  console.error(z.prettifyError(r.error));
}
```

Each helper keeps every message and is typed from the schema, so `fieldErrors.sku` and
`properties.shipTo` autocomplete.

### Real output (4.6.7)

Input: `{ sku: "a", qty: 0, shipTo: { zip: "abc" } }`.

```json
{
  "formErrors": [],
  "fieldErrors": {
    "sku": ["Too small: expected string to have >=3 characters"],
    "qty": ["Too small: expected number to be >0"],
    "shipTo": ["Invalid string: must match pattern /^\\d{5}$/"]
  }
}
```

`flattenError` files the nested `shipTo.zip` issue under `shipTo`; `treeifyError` keeps the depth:

```json
{
  "errors": [],
  "properties": {
    "sku": { "errors": ["Too small: expected string to have >=3 characters"] },
    "qty": { "errors": ["Too small: expected number to be >0"] },
    "shipTo": { "errors": [], "properties": { "zip": { "errors": ["Invalid string: must match pattern /^\\d{5}$/"] } } }
  }
}
```

`prettifyError`:

```text
✖ Too small: expected string to have >=3 characters
  → at sku
✖ Too small: expected number to be >0
  → at qty
✖ Invalid string: must match pattern /^\d{5}$/
  → at shipTo.zip
```

### Notes

- Both helpers take an optional mapper, e.g. `z.flattenError(err, (iss) => iss.code)`, to collect
  codes instead of messages.
- Issues with `path: []` (object-level refines without `path`) go to `formErrors` / the root
  `errors`.
- `z.formatError()` also exists but the docs mark it deprecated; use `z.treeifyError()`.
- `prettifyError` output contains messages and paths only, but messages can quote patterns or
  allowed values; still treat it as log data, not client output (ZOD-ERROR-03).

## ZOD-ERROR-03 Never expose or log raw input from validation errors

- **`ZOD-ERROR-03`** Never expose or log the rejected input: leave `reportInput` off, never interpolate `iss.input` into a message and never send the whole `ZodError` to the client.

Since: zod 4.0. Docs: https://zod.dev/error-customization#include-input-in-issues

Request bodies carry passwords, tokens, card numbers and personal data. Zod 4 leaves the rejected
value out of each issue by default; it adds `issue.input` only when you parse with
`reportInput: true`. Turning that on in production, interpolating `iss.input` into messages, or
sending the whole `ZodError` to the client puts that data in responses and log pipelines.

### Bad

```ts
const loginSchema = z.object({ email: z.email(), password: z.string().min(12) });

declare const body: unknown;
declare const log: { warn(msg: string, data: unknown): void };
declare function reply(status: number, payload: unknown): Response;

export function handleLogin(): Response {
  const r = loginSchema.safeParse(body, { reportInput: true });
  if (!r.success) {
    log.warn("login rejected", r.error.issues); // issue.input holds the short password
    return reply(400, r.error);                   // serializes every issue, input included
  }
  return reply(200, { ok: true });
}
```

Run on 4.6.7 with `password: "hunter2"`, `JSON.stringify(r.error)` is
`{"name":"ZodError","message":"[ … \"input\": \"hunter2\" … ]"}`, so the password reaches both the
log line and the response body.

### Good

```ts
const loginSchema = z.object({ email: z.email(), password: z.string().min(12) });

declare const body: unknown;
declare const log: { warn(msg: string, data: unknown): void };
declare function reply(status: number, payload: unknown): Response;

type ClientIssue = { path: string; message: string };

function toClientIssues(err: z.ZodError): ClientIssue[] {
  return err.issues.map((iss) => ({ path: z.core.toDotPath(iss.path), message: iss.message }));
}

export function handleLogin(): Response {
  const r = loginSchema.safeParse(body); // reportInput defaults to false
  if (!r.success) {
    log.warn("login rejected", r.error.issues.map((i) => ({ path: i.path, code: i.code })));
    return reply(400, { errors: toClientIssues(r.error) });
  }
  return reply(200, { ok: true });
}
```

The client gets field paths and messages only, and the log gets paths and codes only.

### Notes

- Confirmed on 4.6.7: without `reportInput`, issue keys are `code`, `path`, `message` plus
  code-specific fields (`minimum`, `expected`, …); with it, `input` is added.
- `reportInput` is a parse option (`ParseContext.reportInput`, default `false`). Keep it for local
  debugging and tests.
- Error functions always receive `iss.input`, even when `reportInput` is off. A message like
  `` `got ${iss.input}` `` copies the value into `message`; do not write that.
- Some issue fields still echo the request: `unrecognized_keys` lists the extra key names, and
  `invalid_value`/`regex` messages quote the allowed values or pattern. Key names are
  attacker-controlled text, so escape them before rendering in HTML.
- `ZodError.message` is the JSON of the issues array, so logging `String(err)` has the same
  content as logging `err.issues`.

## ZOD-ERROR-04 Branch and assert on issue code and path, not message text

- **`ZOD-ERROR-04`** Branch and assert on the `code` and `path` of an issue, never on its `message` text.

Since: zod 4.0. Docs: https://zod.dev/error-customization#internationalization, https://zod.dev/v4/changelog

Messages are for people: they change when you add a custom `error`, load a locale, or upgrade Zod.
The `code` and `path` of each issue are the stable contract. Code that matches on message strings
breaks silently the day someone translates the app, and tests that compare messages fail on every
wording change.

### Bad

```ts
const webhookSchema = z.object({ url: z.url(), secret: z.string().min(32) });

declare const payload: unknown;
const r = webhookSchema.safeParse(payload);
if (!r.success) {
  const badUrl = r.error.issues.some((i) => i.message === "Invalid URL");
  const shortSecret = r.error.issues.some((i) => i.message.includes("characters"));
}
```

After `z.config(z.locales.ptBR())`, the URL issue reads "Formato do URL inválido" and the length
issue reads "Pequeno demais: …" (confirmed on 4.6.7), so both flags turn `false` without any error.

### Good

```ts
const webhookSchema = z.object({ url: z.url(), secret: z.string().min(32) });

declare const payload: unknown;
const r = webhookSchema.safeParse(payload);
if (!r.success) {
  const badUrl = r.error.issues.some((i) => i.code === "invalid_format" && i.path[0] === "url");
  const shortSecret = r.error.issues.some(
    (i) => i.code === "too_small" && i.path[0] === "secret" && i.minimum === 32,
  );
}
```

`i.code` is a string-literal union, so TypeScript narrows `i` and `i.minimum` type-checks after the
`too_small` test.

### Issue codes

Every Zod 4 issue has `code`, `path` and `message`, and `input` when `reportInput` is on. The code selects the extra fields ([source](https://zod.dev/packages/core), `packages/zod/src/v4/core/errors.ts`):

| Code | Raised when | Extra fields |
| --- | --- | --- |
| `invalid_type` | the value is not the schema's type, or is `undefined` where a value is expected | `expected` |
| `too_small`, `too_big` | a length, size, count or number is under or over its limit | `origin`, `minimum` or `maximum`, `inclusive` |
| `invalid_format` | a string fails a format such as `email` or a `regex` | `format`, `pattern` |
| `not_multiple_of` | a number fails `multipleOf` | `divisor` |
| `unrecognized_keys` | a strict object receives keys it does not declare | `keys` |
| `invalid_union` | no option of a union accepts the value | `errors` (the issues of each option) |
| `invalid_key`, `invalid_element` | a record or map key, or a set or map value, fails | `origin`, `issues`, `key` |
| `invalid_value` | the value is not one of an enum or literal's values | `values` |
| `custom` | a `refine`, `superRefine` or `check` adds the issue | `params` |

### Notes

- Zod 3 codes that are gone: `invalid_enum_value` and `invalid_literal` became `invalid_value`;
  `invalid_date` became `invalid_type`; `invalid_string` became `invalid_format`.
- `z.ZodIssueCode` is the Zod 3 enum; Zod 4 keeps it marked `@deprecated` (4.6.7
  `compat.d.ts`). Write the string: `z.ZodIssueCode.custom` → `"custom"`, as in
  `ctx.addIssue({ code: "custom", message: "…" })`.
- To tag your own refinements, pass `params` and branch on `iss.params`:
  `.refine(fn, { error: "…", params: { reason: "coupon_expired" } })`.
- In tests, assert on `{ code, path }`, e.g.
  `expect(err.issues).toContainEqual(expect.objectContaining({ code: "too_small", path: ["qty"] }))`.

## ZOD-ERROR-05 Localize messages with z.config and a built-in locale

- **`ZOD-ERROR-05`** Localize the default messages with `z.config(z.locales.<name>())`, not by rewriting each message with `error` params.

Since: zod 4.0. Docs: https://zod.dev/error-customization#internationalization

Zod 4 ships translated error maps for many languages. You select one with
`z.config(z.locales.<name>())`, which sets the lowest-priority (locale) error map for the whole
process. Rewriting every default message by hand with `error` params duplicates work, misses
issue types you did not think of, and drifts from Zod's own wording.

### Bad

```ts
const invoiceSchema = z.object({
  number: z.string({ error: "Campo obrigatório" }).min(5, "Muito curto"),
  total: z.number({ error: "Deve ser um número" }).positive("Deve ser positivo"),
  dueDate: z.iso.date(), // forgot this one: message stays in English
});
```

Each field needs its own Portuguese text, and anything not covered (`dueDate` here) still answers
"Invalid ISO date".

### Good

```ts
z.config(z.locales.ptBR());

const invoiceSchema = z.object({
  number: z.string().min(5),
  total: z.number().positive(),
  dueDate: z.iso.date(),
});
// z.number().safeParse("x") -> "Entrada inválida: esperava um número, recebeu um texto"
```

Every default message, for every issue code, now comes from the `pt-BR` map. Schema- or
check-level `error` params still win where you need product-specific text.

### Portuguese locales in 4.6.7

| Export | File | Variant |
| --- | --- | --- |
| `z.locales.ptBR` | `zod/v4/locales/pt-BR` | Brazilian Portuguese ("arquivo", "registro") |
| `z.locales.pt` | `zod/v4/locales/pt` | European Portuguese ("ficheiro", "registo") |

### zod/mini

`zod/mini` loads no locale, so every issue's message is just "Invalid input" until you call
`z.config` yourself:

```ts
import * as z from "zod/mini";
import { ptBR } from "zod/locales";

z.config(ptBR());
z.number().safeParse("x"); // "Entrada inválida: esperava um número, recebeu um texto"
```

Confirmed on 4.6.7: before `z.config`, `z.number().safeParse("x")` from `zod/mini` reports
`"message": "Invalid input"`.

### Notes

- The regular `zod` package registers `en` automatically; an explicit `z.config(z.locales.xx())`
  replaces it regardless of import order.
- `z.config` is global. Call it once at startup; do not switch locale per request on a shared
  server. For per-request language, keep Zod's messages as-is and translate on render by
  `issue.code` (ZOD-ERROR-04), or pass a per-parse `error` function.
- To load a locale on demand: `const { default: ptBR } = await import("zod/v4/locales/pt-BR.js");`
  then `z.config(ptBR())`.
