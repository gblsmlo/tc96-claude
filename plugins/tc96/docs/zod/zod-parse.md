---
title: Zod parse
kind: guide
description: "Where and how a Zod schema parses input: safeParse, async schemas, inferred types and the parse boundary. Read when writing or reviewing the code that calls a schema."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: ZOD-PARSE
rules: [SCH]
aliases: []
---

# Zod parse

## Contents

- [ZOD-PARSE-01 Use safeParse for untrusted input](#zod-parse-01-use-safeparse-for-untrusted-input)
- [ZOD-PARSE-02 Parse async schemas with parseAsync or safeParseAsync](#zod-parse-02-parse-async-schemas-with-parseasync-or-safeparseasync)
- [ZOD-PARSE-03 Derive types from schemas with z.infer, z.input and z.output](#zod-parse-03-derive-types-from-schemas-with-zinfer-zinput-and-zoutput)
- [ZOD-PARSE-04 Parse once at the boundary and pass typed data inward](#zod-parse-04-parse-once-at-the-boundary-and-pass-typed-data-inward)

## ZOD-PARSE-01 Use safeParse for untrusted input

- **`ZOD-PARSE-01`** Parse input that a caller or another system controls with `.safeParse()` and handle the failed result; use `.parse()` only where a failure is a bug or must stop the process.

Since: zod 4.0. Docs: https://zod.dev/basics#handling-errors, https://zod.dev/error-formatting

`.parse()` throws a `ZodError` when the input is invalid; `.safeParse()` never throws and returns
`{ success: true, data }` or `{ success: false, error }`. Bad input from a client is an expected
outcome, not a bug. Using `.parse()` there turns a 400 into an unhandled exception (a 500, a crashed
worker, or a lost queue message) unless every caller remembers a `try/catch`.

### Bad

```ts
const createOrderSchema = z.object({ sku: z.string(), quantity: z.number().int().positive() });
declare function createOrder(o: z.infer<typeof createOrderSchema>): Promise<{ id: string }>;

export async function handlePost(req: Request): Promise<Response> {
  const order = createOrderSchema.parse(await req.json()); // throws on bad input
  const created = await createOrder(order);
  return Response.json(created, { status: 201 });
}
```

A request with `quantity: 0` throws out of the handler and surfaces as a 500 instead of a 400.

### Good

```ts
const createOrderSchema = z.object({ sku: z.string(), quantity: z.number().int().positive() });
declare function createOrder(o: z.infer<typeof createOrderSchema>): Promise<{ id: string }>;

export async function handlePost(req: Request): Promise<Response> {
  const result = createOrderSchema.safeParse(await req.json());
  if (!result.success) {
    return Response.json({ errors: z.flattenError(result.error).fieldErrors }, { status: 400 });
  }
  const created = await createOrder(result.data); // result.data is typed
  return Response.json(created, { status: 201 });
}
```

The failure is a value the handler must look at, and `result.data` is only reachable after the check.

### Notes

- `.parse()` is right when a failure means the program is wrong or cannot run, for example
  reading env vars at startup. Crashing early with a clear message is the goal there:

  ```ts
  const envSchema = z.object({ DATABASE_URL: z.url(), PORT: z.coerce.number().int().default(3000) });
  export const env = envSchema.parse(process.env); // stops the process at boot if misconfigured
  ```

- Also fine: data your own code just built (tests, internal invariants), where a throw is a bug report.
- For readable logs use `z.prettifyError(error)`; for form field maps use `z.flattenError(error)`.
- Async schemas need `.safeParseAsync()` (see ZOD-PARSE-02).

## ZOD-PARSE-02 Parse async schemas with parseAsync or safeParseAsync

- **`ZOD-PARSE-02`** A schema with an async refinement or transform anywhere inside it must be parsed with `.parseAsync()` or `.safeParseAsync()`, never with `.parse()` or `.safeParse()`.

Since: zod 4.0. Docs: https://zod.dev/basics#parsing-data, https://zod.dev/codecs#async-and-safe-variants

A schema becomes async as soon as any refinement or transform anywhere inside it returns a
Promise. Zod cannot run that from a synchronous method. In 4.6.7 both `.parse()` and
`.safeParse()` throw `$ZodAsyncError` with the message
`Encountered Promise during synchronous parse. Use .parseAsync() instead.`
Note that `.safeParse()` throws here too, so the usual "safeParse never throws" assumption breaks.

### Bad

```ts
declare function emailTaken(email: string): Promise<boolean>;

const signUpSchema = z.object({
  email: z.email().refine(async (e) => !(await emailTaken(e)), "Email already registered"),
  password: z.string().min(12),
});

declare const body: unknown;
const result = signUpSchema.safeParse(body); // throws $ZodAsyncError, does not return a result
```

Every call throws `Encountered Promise during synchronous parse`, whatever the input.

### Good

```ts
declare function emailTaken(email: string): Promise<boolean>;

const signUpSchema = z.object({
  email: z.email().refine(async (e) => !(await emailTaken(e)), "Email already registered"),
  password: z.string().min(12),
});

export async function validateSignUp(body: unknown) {
  const result = await signUpSchema.safeParseAsync(body);
  if (!result.success) return { ok: false as const, issues: result.error.issues };
  return { ok: true as const, user: result.data };
}
```

`safeParseAsync` awaits every async check and returns the same result shape as `safeParse`.

### Notes

- The same applies to async `.transform()`, `.superRefine()` and `.check()` callbacks, and to
  any schema that nests one (an async field makes the whole object async).
- TypeScript does not flag this; the schema type does not record "async". Name such schemas
  clearly or keep the async check out of the schema (run it after a sync parse).
- Codecs have `decodeAsync` / `safeDecodeAsync` for the same reason.

## ZOD-PARSE-03 Derive types from schemas with z.infer, z.input and z.output

- **`ZOD-PARSE-03`** `SCH-03` in Zod: the type of parsed data is `z.infer<typeof S>` (same as `z.output`) and the type of what callers send is `z.input<typeof S>`, never a hand-written interface beside the schema.

Since: zod 4.0. Docs: https://zod.dev/basics#inferring-types

A schema already describes the shape, so a hand-written interface next to it is a second copy that
drifts: a field gets added to one and not the other, and TypeScript stays silent because the
two are never compared. `z.infer<typeof S>` (same as `z.output`) gives the type after parsing;
`z.input<typeof S>` gives the type the schema accepts. They differ whenever the schema has a
`.transform()`, a `.default()`, or a `z.coerce` field.

### Bad

```ts
const invoiceSchema = z.object({
  id: z.uuid(),
  total: z.coerce.number(),
  status: z.enum(["draft", "sent", "paid"]).default("draft"),
});

interface InvoiceData {
  id: string;
  total: number;
  status: "draft" | "sent"; // drifted: "paid" missing
}

declare const raw: unknown;
// @ts-expect-error parse output has status "paid" too, which InvoiceData does not allow
const invoice: InvoiceData = invoiceSchema.parse(raw);
```

The interface and the schema disagree; the mismatch shows up only where they meet, if at all.

### Good

```ts
const invoiceSchema = z.object({
  id: z.uuid(),
  total: z.coerce.number(),
  status: z.enum(["draft", "sent", "paid"]).default("draft"),
  issuedAt: z.iso.date().transform((s) => new Date(s)),
});

export type Invoice = z.infer<typeof invoiceSchema>;
// { id: string; total: number; status: "draft" | "sent" | "paid"; issuedAt: Date }

export type InvoiceInput = z.input<typeof invoiceSchema>;
// { id: string; total: unknown; status?: "draft" | "sent" | "paid" | undefined; issuedAt: string }
```

One source of truth; the input type documents what callers may send, the output type what code receives.

### Notes

Where input and output differ:

| Schema piece | `z.input` | `z.output` / `z.infer` |
| --- | --- | --- |
| `z.string().transform((s) => s.length)` | `string` | `number` |
| `z.string().default("x")` | `string \| undefined` (optional key) | `string` |
| `z.coerce.number()` | `unknown` | `number` |
| `z.stringbool()` | `string` | `boolean` |

- Use `z.input` for the type of a form's raw values or a client SDK's request payload, and
  `z.output` for what handlers and services receive.
- Name the schema in camelCase with a `Schema` suffix (`invoiceSchema`) and the type in PascalCase (`type Invoice`): values and types never clash, and a reader tells them apart at a glance.

## ZOD-PARSE-04 Parse once at the boundary and pass typed data inward

- **`ZOD-PARSE-04`** Parse once where data enters the program and pass the inferred type inward; an inner function never takes `unknown` or `any` to parse again.

Since: zod 4.0. Docs: https://zod.dev/basics

Zod gives the most value at the point where data enters the program from somewhere you do not
control. Parse there, once, and let the rest of the code take the inferred type. If inner
functions accept `unknown` or `any` and re-parse (or skip parsing), you get duplicated work,
inconsistent error handling, and places where unchecked data slips through.

### Bad

```ts
declare function sendEmail(to: string, body: string): Promise<void>;

export async function notifyCustomer(payload: any) {
  // no check: payload.email may be undefined or a number
  await sendEmail(payload.email, `Order ${payload.orderId} shipped`);
}

export async function onMessage(raw: string) {
  await notifyCustomer(JSON.parse(raw)); // `any` flows inward unchecked
}
```

A malformed message reaches `sendEmail` with a wrong value, far from where it came in.

### Good

```ts
const orderShippedSchema = z.object({ orderId: z.string(), email: z.email() });
type OrderShipped = z.infer<typeof orderShippedSchema>;
declare function sendEmail(to: string, body: string): Promise<void>;

export async function notifyCustomer(event: OrderShipped) {
  await sendEmail(event.email, `Order ${event.orderId} shipped`);
}

export async function onMessage(raw: string) {
  let json: unknown;
  try { json = JSON.parse(raw); } catch { return { ack: false, reason: "invalid JSON" }; }
  const result = orderShippedSchema.safeParse(json);
  if (!result.success) return { ack: false, reason: z.prettifyError(result.error) };
  await notifyCustomer(result.data);
  return { ack: true };
}
```

The consumer validates once; `notifyCustomer` takes a typed event and has no checks of its own.

### Notes

| Boundary | Where to parse | Usual method |
| --- | --- | --- |
| HTTP request (body, query, params) | Top of the route handler or in validation middleware | `safeParse`, reply with the error response the HTTP contract sets |
| Env vars | One module loaded at startup, export the result | `parse` (crash at boot) |
| Form submit | Submit handler, before any API call | `safeParse`, map errors to fields |
| `fetch` response from another service | Right after `await res.json()` in the client wrapper | `safeParse`, treat failure as an upstream error |
| Queue / webhook message | Consumer entry, before any side effect | `safeParse`, reject or dead-letter on failure |
| `localStorage` / files / DB JSON columns | Where the value is read | `safeParse`, fall back or migrate |

- Query strings and env vars are strings: check the text, then coerce
  (`z.string().trim().min(1).pipe(z.coerce.number<string>().int())`), and use `z.stringbool()` for
  flags. Why a bare `z.coerce.number()` is wrong there: ZOD-SCHEMA-03.
- Data produced by your own typed code does not need re-parsing inside the program.
