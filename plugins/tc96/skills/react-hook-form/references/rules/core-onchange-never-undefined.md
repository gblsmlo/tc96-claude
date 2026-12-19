---
id: RHF-CORE-06
aliases: [RHF-CTRL-02]
title: Never pass undefined to field.onChange; clear with null or an empty string
since: "7.0"
docs:
  - https://react-hook-form.com/docs/usecontroller
---

# Never pass undefined to field.onChange; clear with null or an empty string

The docs state the value sent through `field.onChange` should not be
`undefined`. A controlled input whose value becomes `undefined` turns
uncontrolled, React warns, and the field no longer shows what the form
holds. A "clear" button or a select's empty option is where `undefined`
slips in.

## Bad

```tsx
declare function Combobox(props: { value: string | null; onChange: (v: string | undefined) => void }): ReactNode;

function AssigneeField({ control }: { control: Control<{ assignee: string | null }> }) {
  return (
    <Controller
      control={control}
      name="assignee"
      render={({ field }) => <Combobox value={field.value} onChange={(v) => field.onChange(v)} />}
    />
  );
}
```

Clearing the combobox sends `undefined`.

## Good

```tsx
declare function Combobox(props: { value: string | null; onChange: (v: string | undefined) => void }): ReactNode;

function AssigneeField({ control }: { control: Control<{ assignee: string | null }> }) {
  return (
    <Controller
      control={control}
      name="assignee"
      render={({ field }) => <Combobox value={field.value} onChange={(v) => field.onChange(v ?? null)} />}
    />
  );
}
```

## Notes

- Use `null` when the schema has a "no value" state
  (`z.string().nullable()`), `""` for a text field the schema requires.
- A native input under `useController` also needs `value={field.value ?? ""}`
  when the default can be `null`.
