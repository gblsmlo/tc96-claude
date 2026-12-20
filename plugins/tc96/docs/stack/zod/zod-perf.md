---
title: Zod perf
kind: guide
description: "How to keep Zod schemas cheap to build, type-check, ship and run. Read when a schema is built per call, grows large, ships to a browser or sits on a hot path."
version: 1.0.0
origin: tc96-claude
local-changes: []
defines: ZOD-PERF
aliases: []
---

# Zod perf

## Contents

- [ZOD-PERF-01 Build schemas once at module scope](#zod-perf-01-build-schemas-once-at-module-scope)
- [ZOD-PERF-02 Compose large objects by spreading shapes, not chaining .extend](#zod-perf-02-compose-large-objects-by-spreading-shapes-not-chaining-extend)
- [ZOD-PERF-03 Use zod/mini only under a strict client bundle budget](#zod-perf-03-use-zodmini-only-under-a-strict-client-bundle-budget)
- [ZOD-PERF-04 Compile hot-path schemas once with z.compile](#zod-perf-04-compile-hot-path-schemas-once-with-zcompile)

## ZOD-PERF-01 Build schemas once at module scope

- **`ZOD-PERF-01`** Build each schema, and each variant made with `pick`, `omit`, `partial` or `extend`, once at module scope, never inside a handler, a render or a loop.

Since: zod 4.0. Docs: https://zod.dev/compile

A Zod schema is a reusable object. Building one allocates a tree of schema instances, and
Zod 4 also generates a fast path for an object schema on its first parse (unless
`z.config({ jitless: true })` is set). A schema built inside a request handler, a React render or a
loop pays that setup cost on every call and never reuses it. Build each schema, and each
variant made with `pick`, `omit`, `partial` or `extend`, once at the top level of a module.

### Bad

```ts
declare function saveOrder(o: { sku: string; qty: number }): Promise<void>;

export async function handleCreateOrder(body: unknown) {
  const createOrderSchema = z.object({              // rebuilt on every request
    sku: z.string().min(1),
    qty: z.number().int().min(1),
  });
  const patchOrderSchema = createOrderSchema.partial();   // and so is the variant
  await saveOrder(createOrderSchema.parse(body));
  return patchOrderSchema;
}
```

In a local run on 4.6.7 (bun, 50,000 parses of a four-field object), rebuilding per call was
about 90 times slower than reusing one, and about 22 times slower with `jitless: true`.

### Good

```ts
declare function saveOrder(o: CreateOrder): Promise<void>;

const createOrderSchema = z.object({
  sku: z.string().min(1),
  qty: z.number().int().min(1),
});
type CreateOrder = z.infer<typeof createOrderSchema>;
const patchOrderSchema = createOrderSchema.partial();

export async function handleCreateOrder(body: unknown) {
  const result = createOrderSchema.safeParse(body);
  if (!result.success) return { status: 400, issues: result.error.issues.length };
  await saveOrder(result.data);
  return { status: 201 };
}
```

Each schema is built once and its first-parse setup is reused by every request.

### Notes

- The exact ratio depends on the runtime and schema size; the direction does not.
- Schemas that truly depend on runtime data (a list of allowed ids loaded per tenant) can be
  built per request, but cache them by key instead of rebuilding per call.
- `z.compile()` (ZOD-PERF-04) only pays off for schemas that live this long.

## ZOD-PERF-02 Compose large objects by spreading shapes, not chaining .extend

- **`ZOD-PERF-02`** Compose a large object by spreading `.shape` into `z.object()`, not by chaining `.extend()`.

Since: zod 4.0. Docs: https://zod.dev/api#extend

`.extend()` is fine for one step, but its types are costly on large schemas. The Zod docs say
the cost grows quadratically when `.extend()` calls are chained, because of a TypeScript
limitation, and call spreading `.shape` into `z.object()` "more tsc-efficient". The runtime
result is the same; the difference is editor and `tsc` speed.

### Bad

```ts
const auditSchema = z.object({ createdAt: z.iso.datetime(), updatedAt: z.iso.datetime() });
const billingSchema = z.object({ vatId: z.string().optional(), currency: z.enum(["usd", "eur"]) });
const shippingSchema = z.object({ street: z.string(), city: z.string(), zip: z.string() });

const customerSchema = z
  .object({ id: z.uuid(), email: z.email() })
  .extend(auditSchema.shape)
  .extend(billingSchema.shape)
  .extend(shippingSchema.shape);
```

Each chained `.extend()` makes TypeScript recompute the growing shape type.

### Good

```ts
const auditSchema = z.object({ createdAt: z.iso.datetime(), updatedAt: z.iso.datetime() });
const billingSchema = z.object({ vatId: z.string().optional(), currency: z.enum(["usd", "eur"]) });
const shippingSchema = z.object({ street: z.string(), city: z.string(), zip: z.string() });

const customerSchema = z.object({
  id: z.uuid(),
  email: z.email(),
  ...auditSchema.shape,
  ...billingSchema.shape,
  ...shippingSchema.shape,
});
```

One object literal gives TypeScript one shape to compute, and the same code works in Zod Mini.

### Notes

- Spreading keeps only the fields: the result uses the strictness of the constructor you call.
  Use `z.strictObject({ ...A.shape })` or `z.looseObject(...)` when that matters.
- Later keys overwrite earlier ones, as with `.extend()`. Use `.safeExtend()` when an override
  must stay assignable to the original field.

## ZOD-PERF-03 Use zod/mini only under a strict client bundle budget

- **`ZOD-PERF-03`** Use `zod/mini` only under a strict client bundle budget, and call `z.config(en())` to load a locale.

Since: zod 4.0. Docs: https://zod.dev/packages/mini

`zod/mini` has the same features as `zod` with a functional, tree-shakable API: wrappers are
functions (`z.optional(x)`) and checks go through `.check(z.minLength(1))`. It is smaller in a
browser bundle, but it is more verbose and loads no locale, so every message is
"Invalid input" until you call `z.config(en())`. The docs recommend regular Zod unless bundle
size is an unusually strict constraint; on the server it buys nothing.

### Bad

```ts
import * as z from "zod/mini";

// Server-side env parsing: bundle size does not matter here.
const envSchema = z.object({
  DATABASE_URL: z.url(),
  PORT: z.optional(z.coerce.number().check(z.int(), z.gte(1), z.lte(65535))),
});
// A bad PORT produces the issue message "Invalid input" (no locale loaded).
```

Harder to read, and errors lose their English messages, for no size benefit.

### Good

```ts
// Server: regular Zod
const envSchema = z.object({
  DATABASE_URL: z.url(),
  PORT: z.coerce.number().int().min(1).max(65535).optional(),
});
```

```ts
// Size-critical browser widget: the same rules in Zod Mini, with English messages loaded
import * as z from "zod/mini";
import { en } from "zod/locales";
z.config(en());

const newsletterFormSchema = z.object({
  email: z.email(),
  name: z.optional(z.string().check(z.minLength(1), z.maxLength(80))),
});
```

Use the chain API by default; switch a client entry point to Mini only when you measured a need.

### Notes

- Docs figures (gzip): an object of string, number and boolean is about 4.0 kB with Mini
  versus 13.1 kB with Zod. Measure your own bundle before switching.
- Confirmed on 4.6.7: without a locale, Mini issues read "Invalid input"; after `z.config(en())`
  they read e.g. "Invalid email address".

## ZOD-PERF-04 Compile hot-path schemas once with z.compile

- **`ZOD-PERF-04`** On a hot path, compile the final schema once at module scope with `z.compile(schema)` (zod 4.5 or later), after every `.extend()` or `.refine()`.

Since: zod 4.5. Docs: https://zod.dev/compile

Since 4.5, `z.compile(schema)` returns a copy of a schema with a generated fast path for
valid input; the original is left unchanged. Invalid input falls back to the normal parser, so
errors are the same and failures gain little. Methods such as `.extend()` or `.refine()` on a
compiled schema return an uncompiled schema, so compile the final schema, once, at module scope.

### Bad

```ts
declare const events: unknown[];

const eventSchema = z.compile(z.object({ id: z.string(), type: z.string(), ts: z.number() }));
// .extend() returns a new, uncompiled schema
const paymentEventSchema = eventSchema.extend({ amountCents: z.number().int() });

for (const e of events) {
  // compiling inside the loop throws the work away every time
  z.compile(paymentEventSchema).parse(e);
}
```

The schema that is actually parsed is never the compiled one that gets reused.

### Good

```ts
declare const events: unknown[];

const paymentEventSchema = z.compile(
  z.object({ id: z.string(), type: z.string(), ts: z.number(), amountCents: z.number().int() }),
  { strict: true }, // throw at startup if this schema cannot be compiled
);

for (const e of events) {
  if (paymentEventSchema.validate(e)) continue; // boolean check, skips building errors (4.6+)
  console.warn(paymentEventSchema.safeParse(e).error?.issues);
}
```

The final schema is compiled once and reused; `strict: true` makes a silent fallback visible.

### Notes

- Without `strict`, a schema the compiler cannot handle is returned as is and runs on the
  normal parser (confirmed: an async `.refine()` comes back unchanged, and with
  `{ strict: true }` it throws). The docs list async checks and transforms, `z.xor()`,
  recursive schemas, `z.coerce.*`, checks with a custom `when` and `.catch()` with a callback.
- Encoding (`z.encode`) and async parsing always use the normal parser.
- `import "zod/compile"` in an application's entry point compiles every schema built after it
  on first parse. The docs say not to use it in libraries.
- It relies on `new Function`. Under a CSP without `unsafe-eval`, set
  `z.config({ jitless: true })`; global mode then stands down.
- Gains are largest for big objects, arrays and tuples with mostly valid input; small schemas
  gain little. The compiler adds about 7 kB gzipped when used.
- `.validate(data)` narrows `data` to the schema's input type, not its output.
