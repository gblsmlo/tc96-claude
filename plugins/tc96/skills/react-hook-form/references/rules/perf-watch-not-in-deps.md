---
id: RHF-PERF-03
title: Never put a watch or useWatch result in an effect's dependency list
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usewatch
  - https://react-hook-form.com/docs/useform/watch
---

# Never put a watch or useWatch result in an effect's dependency list

The docs say these results are optimized for rendering, not for effect
dependencies; `watch()` returns a new object each render, so an effect on it
runs every render. An effect that writes back to the form from there is the
usual render loop. React to a change with `subscribe`; derive a rendered
value in render.

## Bad

```tsx
function ShippingCost() {
  const { control, setValue } = useFormContext<{ country: string; shipping: number }>();
  const country = useWatch({ control, name: "country" });
  useEffect(() => {
    setValue("shipping", country === "BR" ? 0 : 25);
  }, [country, setValue]);
  return null;
}
```

## Good

```tsx
function ShippingCost() {
  const { subscribe, setValue } = useFormContext<{ country: string; shipping: number }>();
  useEffect(
    () =>
      subscribe({
        name: "country",
        formState: { values: true },
        callback: ({ values }) => setValue("shipping", values.country === "BR" ? 0 : 25),
      }),
    [subscribe, setValue],
  );
  return null;
}
```

## Notes

- A value that only shows on screen needs no form field and no effect:
  compute it from `useWatch` during render (`perf-no-root-watch.md`).
