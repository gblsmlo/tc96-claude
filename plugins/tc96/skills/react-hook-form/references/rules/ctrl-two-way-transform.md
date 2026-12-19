---
id: RHF-CTRL-09
title: Format and parse a displayed value with Controller and two pure functions
since: "7.0"
docs:
  - https://react-hook-form.com/advanced-usage#TransformandParse
---

# Format and parse a displayed value with Controller and two pure functions

When the user sees one text and the form stores another value (currency,
percentage, a phone mask), the conversion runs both ways: stored to shown on
every render, typed to stored on every change. `setValueAs` and `valueAs*`
convert only what comes in, and nothing formats what goes out, so the input
shows the raw stored value or loses the user's typing. The docs' answer is a
controlled field with an input function and an output function.

## Bad

```tsx
function PriceField() {
  const { register } = useFormContext<{ priceCents: number }>();
  // parses on the way in, but the input never shows "R$ 12,34"
  return <input {...register("priceCents", { setValueAs: (v: string) => Number(v.replace(/\D/g, "")) })} />;
}
```

## Good

```tsx
const toDisplay = (cents: number | null) =>
  new Intl.NumberFormat("pt-BR", { style: "currency", currency: "BRL" }).format((cents ?? 0) / 100);
const toCents = (text: string) => Number(text.replace(/\D/g, "") || 0);

function PriceField({ control }: { control: Control<{ priceCents: number }> }) {
  return (
    <Controller
      control={control}
      name="priceCents"
      render={({ field }) => (
        <input
          {...field}
          type="text"
          inputMode="numeric"
          value={toDisplay(field.value)}
          onChange={(e) => field.onChange(toCents(e.target.value))}
        />
      )}
    />
  );
}
```

Typing `1`, `2`, `3`, `4` shows `R$ 0,01`, `R$ 0,12`, `R$ 1,23`, `R$ 12,34`:
new digits enter at the end, so the cursor never has to be moved.

## Notes

- The schema validates the stored value (`z.int().positive()`); with the
  conversion in the controller, input and output types stay equal and the
  form needs no transform in the schema. Keep one converter: a `z.coerce` or
  `.transform()` on the same field converts twice.
- The decisions that go with it: `ctrl-integer-smallest-unit.md`,
  `ctrl-text-input-for-masks.md`, `ctrl-suffix-outside-value.md`,
  `ctrl-truncate-in-output.md`.
- Editing in the middle of a mask needs caret management, which is outside
  react-hook-form; keep growth at the end.
