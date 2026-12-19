---
id: RHF-REG-03
title: Convert number and date inputs explicitly; the DOM gives strings
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/register
---

# Convert number and date inputs explicitly; the DOM gives strings

`<input type="number">` and `<input type="date">` hand the form a string
(`"42"`, `"2026-08-15"`). A schema that expects a number then fails with a
type error that is not the user's mistake, or a comparison runs on text.
Pick one place to convert, and only one.

## Bad

```tsx
const lineSchema = z.object({ quantity: z.number().int().positive() });

function LineForm() {
  const { register } = useForm({ resolver: zodResolver(lineSchema), defaultValues: { quantity: 1 } });
  // the DOM sends "3": the schema reports "expected number, received string"
  return <input type="number" {...register("quantity")} />;
}
```

## Good

```tsx
const lineSchema = z.object({ quantity: z.number().int().positive() });

function LineForm() {
  const { register } = useForm({ resolver: zodResolver(lineSchema), defaultValues: { quantity: 1 } });
  return <input type="number" {...register("quantity", { valueAsNumber: true })} />;
}
```

## Notes

Which converter, the first yes wins:

| Case | Convert with |
| --- | --- |
| displayed text differs from the stored value (currency, mask) | `Controller` with two functions (`ctrl-two-way-transform.md`) |
| a `Controller` or `useController` field | the schema, or `field.onChange(Number(...))` |
| a resolver exists | the schema, with the pitfalls of `../../../zod/references/rules/schema-coercion-pitfalls.md` (`z.coerce.number()` turns `""` into `0`) |
| no resolver | `valueAsNumber` (number inputs only; empty gives `NaN`), `valueAsDate`, or `setValueAs` (text inputs only; ignored when a `valueAs*` is on) |

- Run on 7.93.0: an emptied `valueAsNumber` field submits `NaN`. A schema
  that must accept "empty" uses `setValueAs: (v) => (v === "" ? null : Number(v))`
  on a text input, or a schema that reads the string.
- Converting in two places (a `valueAs*` option and `z.coerce`) hides which
  one ran; keep one.
