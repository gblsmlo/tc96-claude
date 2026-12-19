---
id: RHF-CTRL-11
title: Use type="text" with inputMode for formatted fields, never type="number"
since: "7.0"
docs:
  - https://react-hook-form.com/advanced-usage#TransformandParse
---

# Use type="text" with inputMode for formatted fields, never type="number"

`<input type="number">` rejects a value like `R$ 1.234,56` and shows an
empty field; it also accepts `e`, `+` and `-` and adds spinners.
`type="text"` with `inputMode` brings the right mobile keyboard without
those costs.

## Bad

```tsx
function PhoneInput(props: { value: string; onChange: (e: { target: { value: string } }) => void }) {
  return <input type="number" value={props.value} onChange={props.onChange} />;
}
```

## Good

```tsx
function PhoneInput(props: { value: string; onChange: (e: { target: { value: string } }) => void }) {
  return <input type="text" inputMode="tel" autoComplete="tel" value={props.value} onChange={props.onChange} />;
}
```

## Notes

| Field | `inputMode` |
| --- | --- |
| an integer quantity, cents typed digit by digit | `numeric` |
| a value with a decimal comma or point | `decimal` |
| a phone number | `tel` |
