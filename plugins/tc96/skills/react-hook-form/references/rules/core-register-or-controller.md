---
id: RHF-CORE-03
aliases: [RHF-CTRL-08]
title: Pick register or Controller by whether the component forwards ref and native events
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/register
  - https://react-hook-form.com/docs/usecontroller/controller
---

# Pick register or Controller by whether the component forwards ref and native events

`register` hands the input a `ref`, `name`, `onChange` and `onBlur`, and
reads the value from the DOM: no render per keystroke. It works only on an
element that takes the `ref` and calls `onChange` with a native event. A
component that takes `value` and calls `onChange(value)` (most selects, date
pickers, comboboxes, rich editors) cannot use it; it needs `Controller` or
`useController`, which make that one field controlled. The reverse also
holds (`RHF-CTRL-08`): `Controller` on an element that forwards `ref` costs
a render per keystroke for nothing, unless the reason is written down.

## Bad

```tsx
type ColorPickerProps = { value: string; onChange: (color: string) => void };
declare function ColorPicker(props: ColorPickerProps): ReactNode;

function ThemeForm() {
  const { register, control } = useForm({ defaultValues: { color: "#000000", title: "" } });
  return (
    <form>
      {/* ColorPicker has no ref and calls onChange with a string: the value never reaches the form */}
      <ColorPicker {...(register("color") as unknown as ColorPickerProps)} />
      {/* a native input under Controller, with no reason */}
      <Controller control={control} name="title" render={({ field }) => <input {...field} />} />
    </form>
  );
}
```

## Good

```tsx
type ColorPickerProps = { value: string; onChange: (color: string) => void };
declare function ColorPicker(props: ColorPickerProps): ReactNode;

function ThemeForm() {
  const { register, control } = useForm({ defaultValues: { color: "#000000", title: "" } });
  return (
    <form>
      <Controller
        control={control}
        name="color"
        render={({ field }) => <ColorPicker value={field.value} onChange={field.onChange} />}
      />
      <input {...register("title")} />
    </form>
  );
}
```

## Notes

- Decide by the component, not by its library: spread `register` on it and
  check whether the value arrives on submit. Many primitives forward `ref`
  and render a hidden native input; their wrappers may not.
- Reasons that justify `useController` on a native input: a reusable field
  component that reads `fieldState` (`ctrl-fieldpath-name.md`), or a two-way
  transform (`ctrl-two-way-transform.md`). Write the reason next to it.
- A `Controller` field loses `valueAsNumber`, `valueAsDate` and `setValueAs`;
  convert in the schema or in `onChange`.
