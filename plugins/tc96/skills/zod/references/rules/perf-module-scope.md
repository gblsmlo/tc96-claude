---
id: ZOD-PERF-01
title: Build schemas once at module scope
since: "4.0"
docs:
  - https://zod.dev/compile
---

# Build schemas once at module scope

A Zod schema is a reusable object. Building one allocates a tree of schema instances, and
Zod 4 also generates a fast path for an object schema on its first parse (unless
`z.config({ jitless: true })` is set). A schema built inside a request handler, a React render or a
loop pays that setup cost on every call and never reuses it. Build each schema, and each
variant made with `pick`, `omit`, `partial` or `extend`, once at the top level of a module.

## Bad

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

## Good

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

## Notes

- The exact ratio depends on the runtime and schema size; the direction does not.
- Schemas that truly depend on runtime data (a list of allowed ids loaded per tenant) can be
  built per request, but cache them by key instead of rebuilding per call.
- `z.compile()` (ZOD-PERF-04 (perf-compile.md)) only pays off for schemas that live this long.
