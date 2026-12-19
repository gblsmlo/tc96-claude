---
id: RHF-CTRL-13
title: Truncate length in the output function, where the value is stored
since: "7.0"
docs:
  - https://react-hook-form.com/advanced-usage#TransformandParse
---

# Truncate length in the output function, where the value is stored

When only the display truncates, the stored value keeps what was pasted
past the limit: the screen shows 11 digits and the form submits 15. Cut in
the function that produces the stored value, and the display follows.

## Bad

```tsx
const toDigits = (text: string) => text.replace(/\D/g, "");
const toMask = (digits: string) => {
  const d = digits.slice(0, 11);
  return d.length <= 2 ? d : `(${d.slice(0, 2)}) ${d.slice(2, 7)}-${d.slice(7)}`;
};
```

## Good

```tsx
const toDigits = (text: string) => text.replace(/\D/g, "").slice(0, 11);
const toMask = (digits: string) =>
  digits.length <= 2 ? digits : `(${digits.slice(0, 2)}) ${digits.slice(2, 7)}-${digits.slice(7)}`;
```

## Notes

- The mask formats; the schema decides validity
  (`z.string().length(11, { error: "Incomplete phone number" })`).
- With one or two digits the mask adds no punctuation, so deleting
  everything leaves an empty field.
