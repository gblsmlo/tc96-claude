---
id: RHF-STATE-05
title: Return subscribe's unsubscribe function from the effect
since: "7.55"
docs:
  - https://react-hook-form.com/docs/useform/subscribe
---

# Return subscribe's unsubscribe function from the effect

`subscribe` returns the function that ends the subscription. An effect that
does not return it leaves the old callback running after each re-run and
after unmount: duplicated saves, and writes to state of an unmounted
component.

## Bad

```tsx
declare function saveDraft(values: { body: string }): void;

function DraftAutosave() {
  const { subscribe } = useFormContext<{ body: string }>();
  useEffect(() => {
    subscribe({ formState: { values: true }, callback: ({ values }) => saveDraft(values) });
  }, [subscribe]);
  return null;
}
```

## Good

```tsx
declare function saveDraft(values: { body: string }): void;

function DraftAutosave() {
  const { subscribe } = useFormContext<{ body: string }>();
  useEffect(() => {
    let timer: ReturnType<typeof setTimeout> | undefined;
    const unsubscribe = subscribe({
      formState: { values: true },
      callback: ({ values }) => {
        clearTimeout(timer);
        timer = setTimeout(() => saveDraft(values), 800);
      },
    });
    return () => {
      clearTimeout(timer);
      unsubscribe();
    };
  }, [subscribe]);
  return null;
}
```

## Notes

- The docs ask to debounce costly work in the callback and to cancel the
  pending call in the cleanup, as above.
