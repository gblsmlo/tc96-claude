---
id: RHF-CTRL-10
title: Store money and rates as integers in the smallest unit, identifiers as digit strings
since: "7.0"
docs:
  - https://react-hook-form.com/advanced-usage#TransformandParse
---

# Store money and rates as integers in the smallest unit, identifiers as digit strings

`19.99 * 100` is `1998.9999999999998`: a value with fixed decimals stored as
a float drifts with every operation, and the form is where the value is
born. Store cents or basis points as integers. A formatted identifier
(phone, tax id, postal code) is not a quantity: as a number it loses a
leading zero.

## Bad

```tsx
type Quote = { total: number; discount: number; phone: number };

const defaults: Quote = { total: 19.99, discount: 0.15, phone: 81999990000 };
```

## Good

```tsx
type Quote = { totalCents: number; discountBasisPoints: number; phoneDigits: string };

const defaults: Quote = { totalCents: 1999, discountBasisPoints: 1500, phoneDigits: "081999990000" };
```

## Notes

- Convert to the API's unit once, where the payload is built after
  `handleSubmit` (`discountBasisPoints / 10000`), unless the API takes cents.
- When the API contract is a decimal string, the codec in
  [`ZOD-PATTERN-02`](../../../../docs/zod/zod-pattern.md) converts at that boundary.
