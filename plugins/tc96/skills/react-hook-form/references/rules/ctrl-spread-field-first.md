---
id: RHF-CTRL-01
title: Spread field first, then override value or onChange
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usecontroller
---

# Spread field first, then override value or onChange

`field` carries `onBlur`, `name`, `ref` and `disabled` besides `value` and
`onChange`. Writing `value` and `onChange` by hand without spreading `field`
drops the others: the field never becomes touched, `mode: "onBlur"` and
`"onTouched"` never fire, and focus on error skips it, all without an error
message.

## Bad

```tsx
function QuantityField({ control }: { control: Control<{ quantity: number }> }) {
  return (
    <Controller
      control={control}
      name="quantity"
      render={({ field }) => (
        <input value={field.value} onChange={(e) => field.onChange(Number(e.target.value))} />
      )}
    />
  );
}
```

## Good

```tsx
function QuantityField({ control }: { control: Control<{ quantity: number }> }) {
  return (
    <Controller
      control={control}
      name="quantity"
      render={({ field }) => (
        <input {...field} onChange={(e) => field.onChange(Number(e.target.value))} />
      )}
    />
  );
}
```

The spread comes first so the override wins; `onBlur`, `name` and `ref` keep
flowing.

## Notes

- For a component whose props are named differently, map each one:
  `<Picker selected={field.value} onSelect={field.onChange} onClose={field.onBlur} inputRef={field.ref} />`.
