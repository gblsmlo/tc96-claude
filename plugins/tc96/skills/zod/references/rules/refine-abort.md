---
id: ZOD-REFINE-04
title: Use abort to stop later checks when they would only add noise
since: "4.0"
docs:
  - https://zod.dev/api#abort
---

# Use abort to stop later checks when they would only add noise

By default every check on a schema runs, even after an earlier one failed, and all failures are
reported together. That is useful for password rules, but noisy (or wasteful) when a later check
only makes sense once an earlier one passed, such as an expensive lookup after a format check.
Mark the gate check with `abort: true` so Zod stops there.

## Bad

```ts
declare function isCouponActive(code: string): boolean;

const couponCode = z
  .string()
  .regex(/^[A-Z0-9]{8}$/, "Coupon codes are 8 letters or digits")
  .refine((code) => isCouponActive(code), "Coupon is not active");

// "abc" -> two issues: the format error and "Coupon is not active",
// and isCouponActive("abc") ran for a value that can never be a coupon.
```

The user sees a second, misleading message, and the lookup runs on input already known to be bad.

## Good

```ts
declare function isCouponActive(code: string): boolean;

const couponCode = z
  .string()
  .regex(/^[A-Z0-9]{8}$/, { error: "Coupon codes are 8 letters or digits", abort: true })
  .refine((code) => isCouponActive(code), "Coupon is not active");

const password = z
  .string()
  .min(10)
  .refine((s) => /\d/.test(s), "Add at least one digit")
  .refine((s) => /[A-Z]/.test(s), "Add at least one uppercase letter");
```

`couponCode` stops after the format error. `password` keeps the default and returns every rule the
password breaks in one response.

## Behaviour confirmed on 4.6.7

| Schema | Input | Issues |
| --- | --- | --- |
| `min(8)` + two refines, no `abort` | `"abc"` | `too_small`, `custom`, `custom` |
| `min(8, { abort: true })` + two refines | `"abc"` | `too_small` only |
| first refine `{ abort: true }` + second refine | `"abc"` | first `custom` only |
| any refine on `z.string()` | `5` | `invalid_type` only (type errors always abort) |

## Notes

- `abort` is accepted by built-in checks (`.min()`, `.regex()`, formats) and by `.refine()`; it
  is part of the shared check definition (`$ZodCheckDef.abort`) in the `.d.ts`.
- Inside `.superRefine()`, issues are continuable by default; add one with `continue: false` to
  stop later checks (confirmed: the next `.refine()` does not run).
- `abort` reaches further than the field: in
  `z.object({ a: z.string().min(3, { abort: true }) }).refine(...)`, a short `a` also skips the
  object-level refine. Use `when` (ZOD-REFINE-03 (refine-cross-field.md)) if that refine must still run.
