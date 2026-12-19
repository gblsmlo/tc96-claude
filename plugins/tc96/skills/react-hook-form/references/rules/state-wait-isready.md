---
id: RHF-STATE-03
title: Wait for isReady before a child writes to the form on mount
since: "7.56"
docs:
  - https://react-hook-form.com/docs/useform/formstate
  - https://react-hook-form.com/docs/usewatch
---

# Wait for isReady before a child writes to the form on mount

React runs a child's effects before its parent's. A child that calls
`setValue` on mount can run before the form's subscriptions exist, and the
write is lost; the docs say the same for a `setValue` that runs before a
`useWatch` subscribes. `formState.isReady` (7.56.0) turns `true` once setup
is done.

## Bad

```tsx
function CouponFromUrl({ code }: { code: string }) {
  const { setValue } = useFormContext<{ coupon: string }>();
  useEffect(() => {
    setValue("coupon", code);
  }, [code, setValue]);
  return null;
}
```

## Good

```tsx
function CouponFromUrl({ code }: { code: string }) {
  const { setValue, control } = useFormContext<{ coupon: string }>();
  const { isReady } = useFormState({ control });
  useEffect(() => {
    if (isReady) setValue("coupon", code);
  }, [isReady, code, setValue]);
  return null;
}
```

## Notes

- A value known before the form mounts belongs in `defaultValues` or
  `values`, with no effect.
- Below 7.56, move the write to the component that calls `useForm`.
