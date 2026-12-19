---
id: RHF-VAL-07
title: Await trigger, and pass several names only on a step change
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/trigger
---

# Await trigger, and pass several names only on a step change

`trigger` returns a promise of `boolean`; `if (!trigger("email"))` is
always false because a promise is truthy. Render isolation holds only for a
single name passed as a string: `trigger(["a", "b"])` and `trigger()`
re-render the whole form state, which is fine once per step and costly in a
typing handler.

## Bad

```tsx
function CouponField() {
  const { register, trigger } = useFormContext<{ coupon: string; total: number }>();
  return (
    <input
      {...register("coupon", {
        onChange: () => {
          if (!trigger(["coupon", "total"])) console.log("invalid");
        },
      })}
    />
  );
}
```

## Good

```tsx
function NextButton({ onNext }: { onNext: () => void }) {
  const { trigger } = useFormContext<{ name: string; email: string }>();
  return (
    <button
      type="button"
      onClick={async () => {
        if (await trigger(["name", "email"], { shouldFocus: true })) onNext();
      }}
    >
      Next
    </button>
  );
}
```

## Notes

- Re-validating one neighbour after a change is `deps` on the field that
  changed (`val-cross-field-refine.md`); a manual `trigger()` does not follow
  `deps`.
- `shouldTouch` (7.87.0) marks the triggered fields touched.
