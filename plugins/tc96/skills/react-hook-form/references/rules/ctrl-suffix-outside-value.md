---
id: RHF-CTRL-12
title: Keep a unit suffix outside the input's value
since: "7.0"
docs:
  - https://react-hook-form.com/advanced-usage#TransformandParse
---

# Keep a unit suffix outside the input's value

A prefix (`R$ `) sits before the typing point and never gets in the way. A
suffix (` %`, ` kg`) inside the value puts the end of the text after the
unit, so each keystroke lands after the `%` unless the caret is moved by
hand. Render the suffix next to the input.

## Bad

```tsx
const toDisplay = (bp: number | null) => `${((bp ?? 0) / 100).toFixed(2)} %`;
const toBasisPoints = (text: string) => Number(text.replace(/\D/g, "") || 0);

function DiscountField({ control }: { control: Control<{ discountBasisPoints: number }> }) {
  return (
    <Controller control={control} name="discountBasisPoints" render={({ field }) => (
      <input {...field} type="text" inputMode="numeric" value={toDisplay(field.value)}
        onChange={(e) => field.onChange(toBasisPoints(e.target.value))} />
    )} />
  );
}
```

## Good

```tsx
const toDisplay = (bp: number | null) => ((bp ?? 0) / 100).toFixed(2);
const toBasisPoints = (text: string) => Number(text.replace(/\D/g, "") || 0);

function DiscountField({ control }: { control: Control<{ discountBasisPoints: number }> }) {
  const id = useId();
  return (
    <Controller control={control} name="discountBasisPoints" render={({ field }) => (
      <>
        <label htmlFor={id}>Discount in percent</label>
        <input {...field} id={id} type="text" inputMode="numeric" value={toDisplay(field.value)}
          onChange={(e) => field.onChange(toBasisPoints(e.target.value))} />
        <span aria-hidden="true">%</span>
      </>
    )} />
  );
}
```

## Notes

- The suffix is decoration for sighted users: `aria-hidden`, with the unit
  named in the label.
