---
description: "Testing what a schema produces: transforms, defaults, codecs and the inferred input and output types."
docs:
  - https://zod.dev/api
  - https://zod.dev/codecs
  - https://zod.dev/basics
  - https://vitest.dev/api/expect-typeof
---

# Testing outputs and types

Scope: tests for what a schema produces: the parsed value of transforms, defaults and codecs, and the `z.input` / `z.output` types. Setup, accept/reject tables and issue assertions are in `testing-schemas.md`.

## Transforms, defaults and codecs

Compare the parsed output, not just `success`: a transform that returns the wrong value still succeeds.

```ts
import { describe, it, expect } from "vitest";
import { z } from "zod";

const searchParamsSchema = z.object({
  q: z.string().trim().toLowerCase(),
  page: z.coerce.number().int().min(1).default(1),
  tags: z.string().transform((s) => s.split(",").filter(Boolean)).optional(),
});

describe("SearchParams", () => {
  it("normalises and fills defaults", () => {
    expect(searchParamsSchema.parse({ q: "  Shoes " })).toEqual({ q: "shoes", page: 1 });
  });
  it("coerces and splits", () => {
    expect(searchParamsSchema.parse({ q: "x", page: "3", tags: "red,,blue" })).toEqual({
      q: "x",
      page: 3,
      tags: ["red", "blue"],
    });
  });
});
```

For codecs, test decode, encode and the round trip:

```ts
import { it, expect } from "vitest";
import { z } from "zod";

const unixSecondsSchema = z.codec(z.int().nonnegative(), z.date(), {
  decode: (s) => new Date(s * 1000),
  encode: (d) => Math.floor(d.getTime() / 1000),
});

it("round-trips unix seconds", () => {
  const date = new Date("2025-03-01T12:00:00Z");
  expect(unixSecondsSchema.encode(date)).toBe(1740830400);
  expect(unixSecondsSchema.decode(1740830400)).toEqual(date);
  expect(unixSecondsSchema.decode(unixSecondsSchema.encode(date))).toEqual(date);
  expect(unixSecondsSchema.safeDecode(-1).success).toBe(false);
});
```

## Type-level tests

Where `z.input` and `z.output` differ: `rules/parse-infer-types.md § Notes`. `expectTypeOf` fails the type check, not the test run, so run `tsc --noEmit` or `vitest --typecheck` in CI.

```ts
import { it, expectTypeOf } from "vitest";
import { z } from "zod";

const invoiceSchema = z.object({
  id: z.uuid(),
  total: z.string().transform(Number),
  paid: z.boolean().default(false),
  page: z.coerce.number(),
  note: z.string().optional(),
});

it("has the expected types", () => {
  expectTypeOf<z.input<typeof invoiceSchema>>().toEqualTypeOf<{
    id: string;
    total: string;
    paid?: boolean | undefined;
    page: unknown;
    note?: string | undefined;
  }>();
  expectTypeOf<z.output<typeof invoiceSchema>>().toEqualTypeOf<{
    id: string;
    total: number;
    paid: boolean;
    page: number;
    note?: string | undefined;
  }>();
  expectTypeOf<z.infer<typeof invoiceSchema>>().toEqualTypeOf<z.output<typeof invoiceSchema>>();
});
```

Check that a schema matches a type you already have, so they cannot drift apart:

```ts
import { it, expectTypeOf } from "vitest";
import { z } from "zod";

interface Customer {
  id: string;
  email: string;
  tags: string[];
}

const customerSchema = z.object({ id: z.string(), email: z.email(), tags: z.array(z.string()) });

it("matches the Customer interface", () => {
  expectTypeOf<z.infer<typeof customerSchema>>().toEqualTypeOf<Customer>();
});
```
