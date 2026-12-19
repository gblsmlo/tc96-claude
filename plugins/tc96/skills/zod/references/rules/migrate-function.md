---
id: ZOD-MIGRATE-05
title: Define validated functions with z.function({ input, output })
since: "4.0"
docs:
  - https://zod.dev/api#functions
---

# Define validated functions with z.function({ input, output })

Zod 4 changed `z.function()`: the argument and return schemas are passed up front as
`{ input, output }`, and the Zod 3 builder methods `.args()` and `.returns()` are gone.
`.implement()` wraps a sync function and `.implementAsync()` wraps an async one; both check
the arguments and the return value and throw a `ZodError` when either is wrong.

## Bad

```ts
const formatCents = z
  .function()
  // @ts-expect-error .args() / .returns() do not exist in Zod 4
  .args(z.number().int())
  .returns(z.string())
  .implement((cents: number) => (cents / 100).toFixed(2));
```

The builder chain does not compile against `"zod"` 4.

## Good

```ts
declare function lookupRate(code: string): Promise<number>;

const formatCents = z
  .function({ input: [z.number().int()], output: z.string() })
  .implement((cents) => (cents / 100).toFixed(2));

const getRate = z
  .function({ input: [z.string().length(3)], output: z.number().positive() })
  .implementAsync(async (code) => lookupRate(code));
```

Parameter types are inferred from `input`, and the async version checks the resolved value.

## Notes

- If `output` is left out, only the arguments are checked.
- The 4.0 changelog says `z.function()` is no longer a schema. In 4.6.7 it is again: it
  returns a `ZodFunction` that extends `ZodType`, and `z.object({ onSave: z.function() })`
  accepts a function and rejects a number (confirmed by running). The docs now call these
  "function schemas".
- `.args()` / `.returns()` are still correct in a file that imports `"zod/v3"`.
