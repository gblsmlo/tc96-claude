---
id: ZOD-PERF-04
title: Compile hot-path schemas once with z.compile
since: "4.5"
docs:
  - https://zod.dev/compile
---

# Compile hot-path schemas once with z.compile

Since 4.5, `z.compile(schema)` returns a copy of a schema with a generated fast path for
valid input; the original is left unchanged. Invalid input falls back to the normal parser, so
errors are the same and failures gain little. Methods such as `.extend()` or `.refine()` on a
compiled schema return an uncompiled schema, so compile the final schema, once, at module scope.

## Bad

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

## Good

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

## Notes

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
