---
description: "Unit tests that a schema accepts and rejects the right inputs: setup, tables, boundaries, issue assertions, async checks."
docs:
  - https://zod.dev/basics
  - https://zod.dev/error-formatting
  - https://zod.dev/api
---

# Testing schemas

Scope: unit tests that a schema accepts and rejects the right inputs, with Vitest or `bun test`: setup, valid and invalid tables, boundaries, asserting on issues, async refinements. Testing parsed output and inferred types is `testing-outputs-and-types.md`.

## Setup

The examples import `describe`, `it`, `expect` and `expectTypeOf` from `"vitest"`. The same files also run under `bun test`, which maps `"vitest"` imports to its own runner (all examples passed under Vitest 3.2.4 and Bun 1.4).

| Command | What it checks |
| --- | --- |
| `vitest run` | runtime assertions |
| `vitest run --typecheck` or `tsc --noEmit` | `expectTypeOf` assertions (they are no-ops at runtime) |
| `bun test` | runtime assertions only |

## What to test

| Test | Why | Where |
| --- | --- | --- |
| a few valid inputs, including the smallest valid one | proves the schema is not too strict | § Valid and invalid tables |
| one invalid input per rule | proves each rule is wired up | § Valid and invalid tables |
| values just inside and just outside each limit | catches off-by-one in `.min` / `.max` / `.gt` | § Boundary values |
| `code` and `path` of each expected issue | stable across Zod versions and locales; messages are not | § Asserting on issues |
| the output of every transform, default and codec | parse results differ from inputs | `testing-outputs-and-types.md § Transforms, defaults and codecs` |
| `z.input` / `z.output` types for schemas with transforms or defaults | the two types differ there | `testing-outputs-and-types.md § Type-level tests` |

## Valid and invalid tables

```ts
import { describe, it, expect } from "vitest";
import { z } from "zod";

const orderLineSchema = z.object({
  sku: z.string().regex(/^[A-Z]{3}-\d{4}$/),
  quantity: z.int().min(1).max(99),
  unitPrice: z.number().nonnegative(),
});

describe("OrderLine", () => {
  it.each([
    { sku: "ABC-0001", quantity: 1, unitPrice: 0 },
    { sku: "XYZ-9999", quantity: 99, unitPrice: 12.5 },
  ])("accepts $sku x $quantity", (line) => {
    expect(orderLineSchema.safeParse(line).success).toBe(true);
  });

  it.each([
    [{ sku: "abc-0001", quantity: 1, unitPrice: 1 }, "invalid_format", ["sku"]],
    [{ sku: "ABC-0001", quantity: 0, unitPrice: 1 }, "too_small", ["quantity"]],
    [{ sku: "ABC-0001", quantity: 100, unitPrice: 1 }, "too_big", ["quantity"]],
    [{ sku: "ABC-0001", quantity: 1.5, unitPrice: 1 }, "invalid_type", ["quantity"]],
    [{ sku: "ABC-0001", unitPrice: 1 }, "invalid_type", ["quantity"]],
  ] as const)("rejects %j with %s", (input, code, path) => {
    const result = orderLineSchema.safeParse(input);
    expect(result.success).toBe(false);
    expect(result.error?.issues).toEqual([expect.objectContaining({ code, path })]);
  });
});
```

`toEqual([expect.objectContaining(...)])` also asserts there is exactly one issue, so an extra unexpected failure makes the test fail. A non-integer for `z.int()` is reported as `invalid_type`, not as a format issue (confirmed).

## Boundary values

Put both sides of every limit in the table: an invalid case alone also passes for a schema that rejects everything. A small helper keeps rows short.

```ts
import { describe, it, expect } from "vitest";
import { z } from "zod";

const discountSchema = z.object({
  percent: z.number().gt(0).lte(50),
  code: z.string().trim().min(4).max(12),
});

const valid = { percent: 10, code: "SPRING" };
const issueAt = (input: unknown) =>
  discountSchema.safeParse(input).error?.issues.map((i) => ({ code: i.code, path: i.path })) ?? [];

describe("Discount boundaries", () => {
  it.each([
    [{ ...valid, percent: 0 }, [{ code: "too_small", path: ["percent"] }]],
    [{ ...valid, percent: 0.01 }, []],
    [{ ...valid, percent: 50 }, []],
    [{ ...valid, percent: 50.01 }, [{ code: "too_big", path: ["percent"] }]],
    [{ ...valid, code: "  abc  " }, [{ code: "too_small", path: ["code"] }]],
    [{ ...valid, code: "abcd" }, []],
    [{ ...valid, code: "a".repeat(13) }, [{ code: "too_big", path: ["code"] }]],
  ])("%j", (input, expected) => {
    expect(issueAt(input)).toEqual(expected);
  });
});
```

Common edges to include:

| Schema | Edge inputs |
| --- | --- |
| `z.string().min(n)` | `""`, `n - 1` chars, `n` chars, whitespace only if you `.trim()` |
| `z.number()` | `0`, negative, `NaN`, `Infinity` (both rejected by `z.number()` in Zod 4) |
| `z.int()` | `1.5`, `2 ** 53` (outside the safe range) |
| `z.email()` / `z.url()` | missing part, extra spaces, uppercase |
| optional / default fields | key missing, key set to `undefined`, key set to `null` |
| `z.strictObject()` | one unknown key (`unrecognized_keys`) |
| arrays | `[]`, one item, max + 1 items, one bad item (path ends in its index) |

## Asserting on issues

Assert on `code` and `path`, not on message text; the rule is `rules/error-branch-on-code.md` and the list of issue codes is `errors.md § Issue codes: what triggers them`. For forms, the keys of `z.flattenError(err).fieldErrors` are stable too.

```ts
import { it, expect } from "vitest";
import { z } from "zod";

const shippingSchema = z.object({
  address: z.object({ zip: z.string().regex(/^\d{5}-\d{3}$/) }),
  items: z.array(z.object({ qty: z.int().positive() })).min(1),
});

it("points at the failing nested field", () => {
  const result = shippingSchema.safeParse({ address: { zip: "123" }, items: [{ qty: 1 }, { qty: 0 }] });
  expect(result.error?.issues).toMatchObject([
    { code: "invalid_format", path: ["address", "zip"] },
    { code: "too_small", path: ["items", 1, "qty"] },
  ]);
  expect(Object.keys(z.flattenError(result.error!).fieldErrors).sort()).toEqual(["address", "items"]);
});
```

`toMatchObject` with an array checks length and order, and each item only for the listed keys.

Test a message only when you wrote it and the product shows it:

```ts
import { it, expect } from "vitest";
import { z } from "zod";

const couponSchema = z.string().length(8, { error: "Coupon codes have 8 characters" });

it("shows the coupon hint", () => {
  expect(couponSchema.safeParse("ABC").error?.issues[0]?.message).toBe("Coupon codes have 8 characters");
});
```

## Async refinements

Which parse method an async schema needs, and what the sync one throws: `rules/parse-async-schemas.md`. In tests, inject the async dependency so the test controls it.

```ts
import { describe, it, expect } from "vitest";
import { z } from "zod";

function makeSignup(isEmailTaken: (email: string) => Promise<boolean>) {
  return z.object({ email: z.email() }).refine(async (v) => !(await isEmailTaken(v.email)), {
    path: ["email"],
    error: "Email already registered",
  });
}

describe("Signup", () => {
  const signup = makeSignup(async (email) => email === "taken@example.com");

  it("rejects a taken email", async () => {
    const result = await signup.safeParseAsync({ email: "taken@example.com" });
    expect(result.error?.issues).toMatchObject([{ code: "custom", path: ["email"] }]);
  });

  it("rejects through parseAsync with a ZodError", async () => {
    await expect(signup.parseAsync({ email: "taken@example.com" })).rejects.toBeInstanceOf(z.ZodError);
  });

  it("needs the async API", () => {
    expect(() => signup.parse({ email: "new@example.com" })).toThrow(/parseAsync/);
  });
});
```

## What to avoid

| Avoid | Example | Do instead |
| --- | --- | --- |
| comparing default message text | `expect(() => Age.parse(17)).toThrow("Too small: expected number to be >=18")` | § Asserting on issues |
| checking only `success` on a schema with a transform | `expect(Amount.safeParse("12,50").success).toBe(true)` | `testing-outputs-and-types.md § Transforms, defaults and codecs` |
| an invalid case with no valid neighbour | `bio: "x".repeat(161)` alone | § Boundary values |
