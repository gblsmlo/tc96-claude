---
id: RHF-PERF-04
title: Read a value inside a handler with getValues, not watch
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/getvalues
---

# Read a value inside a handler with getValues, not watch

`getValues` reads the current value and subscribes to nothing. `watch` in
the component body to use the value only in a click handler pays a
re-render per change for a value the screen never shows. The reverse is
also wrong: `getValues` in render does not update.

## Bad

```tsx
declare function checkCoupon(code: string): void;

function ApplyCoupon() {
  const { watch } = useFormContext<{ coupon: string }>();
  const coupon = watch("coupon");
  return <button type="button" onClick={() => checkCoupon(coupon)}>Apply</button>;
}
```

## Good

```tsx
declare function checkCoupon(code: string): void;

function ApplyCoupon() {
  const { getValues } = useFormContext<{ coupon: string }>();
  return <button type="button" onClick={() => checkCoupon(getValues("coupon"))}>Apply</button>;
}
```

## Notes

- Values for the submit come from `handleSubmit`'s argument, validated; no
  read is needed.
