---
id: RHF-PERF-02
title: Run side effects of value changes through subscribe, not watch(callback)
since: "7.55"
docs:
  - https://react-hook-form.com/docs/useform/subscribe
  - https://react-hook-form.com/docs/useform/watch
---

# Run side effects of value changes through subscribe, not watch(callback)

The docs mark `watch(callback)` deprecated and point to `subscribe`
(7.55.0), which reacts to value and state changes without rendering
anything. Autosave, analytics and logging have no UI, so a render for them
is pure cost.

## Bad

```tsx
declare function track(field: string | undefined): void;

function FieldAnalytics() {
  const { watch } = useFormContext<{ plan: string }>();
  useEffect(() => {
    const { unsubscribe } = watch((_values, { name }) => track(name));
    return () => unsubscribe();
  }, [watch]);
  return null;
}
```

## Good

```tsx
declare function track(field: string | undefined): void;

function FieldAnalytics() {
  const { subscribe } = useFormContext<{ plan: string }>();
  useEffect(() => subscribe({ formState: { values: true }, callback: ({ name }) => track(name) }), [subscribe]);
  return null;
}
```

The arrow returns `subscribe`'s result, which is the cleanup
(`state-subscribe-cleanup.md`).

## Notes

- Below 7.55, `watch(callback)` is the only callback form; keep it with its
  unsubscribe.
