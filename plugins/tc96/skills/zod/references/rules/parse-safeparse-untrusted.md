---
id: ZOD-PARSE-01
title: Use safeParse for untrusted input
since: "4.0"
docs:
  - https://zod.dev/basics#handling-errors
  - https://zod.dev/error-formatting
---

# Use safeParse for untrusted input

`.parse()` throws a `ZodError` when the input is invalid; `.safeParse()` never throws and returns
`{ success: true, data }` or `{ success: false, error }`. Bad input from a client is an expected
outcome, not a bug. Using `.parse()` there turns a 400 into an unhandled exception (a 500, a crashed
worker, or a lost queue message) unless every caller remembers a `try/catch`.

## Bad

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

## Good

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

## Notes

- `.parse()` is right when a failure means the program is wrong or cannot run, for example
  reading env vars at startup. Crashing early with a clear message is the goal there:

  ```ts
  const envSchema = z.object({ DATABASE_URL: z.url(), PORT: z.coerce.number().int().default(3000) });
  export const env = envSchema.parse(process.env); // stops the process at boot if misconfigured
  ```

- Also fine: data your own code just built (tests, internal invariants), where a throw is a bug report.
- For readable logs use `z.prettifyError(error)`; for form field maps use `z.flattenError(error)`.
- Async schemas need `.safeParseAsync()` (see ZOD-PARSE-02 (parse-async-schemas.md)).
