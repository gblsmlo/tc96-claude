---
id: RHF-CTRL-05
title: Pass field.ref to the focusable element
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usecontroller
  - https://react-hook-form.com/docs/useform/setfocus
---

# Pass field.ref to the focusable element

`shouldFocusError` and `setFocus` call `focus()` on what `field.ref`
received. A component that drops the ref, or puts it on a wrapper `div`,
leaves that field out of focus on error: the user submits and nothing
shows where to look.

## Bad

```tsx
declare function DatePicker(props: { value: string; onChange: (v: string) => void; inputRef?: Ref<HTMLInputElement> }): ReactNode;
type Ref<T> = import("react").Ref<T>;

function DueDate({ control }: { control: Control<{ due: string }> }) {
  return (
    <Controller
      control={control}
      name="due"
      render={({ field }) => <DatePicker value={field.value} onChange={field.onChange} />}
    />
  );
}
```

## Good

```tsx
declare function DatePicker(props: { value: string; onChange: (v: string) => void; inputRef?: Ref<HTMLInputElement> }): ReactNode;
type Ref<T> = import("react").Ref<T>;

function DueDate({ control }: { control: Control<{ due: string }> }) {
  return (
    <Controller
      control={control}
      name="due"
      render={({ field }) => <DatePicker value={field.value} onChange={field.onChange} inputRef={field.ref} />}
    />
  );
}
```

## Notes

- `field.ref` accepts any object with a `focus()` method, so a component
  with no DOM input can pass a handle that focuses its trigger.
- Focus order on submit is registration order, not visual order
  (`a11y-focus-order.md`).
