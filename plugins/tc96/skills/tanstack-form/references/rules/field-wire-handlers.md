---
id: TSF-FIELD-01
title: Wire value, handleChange and handleBlur on every input
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/basic-concepts
  - https://tanstack.com/form/latest/docs/reference/classes/FieldApi
---

# Wire value, handleChange and handleBlur on every input

A `form.Field` only knows what its input tells it. Without `onBlur={field.handleBlur}`, the
field's `onBlur` validators never run and `isBlurred` stays `false`; without `handleChange` given
a value of the field's type, the form stores the wrong type (a string in a number field) or
nothing at all. Every input reads `field.state.value` and reports through both handlers.

## Bad

```tsx
function QuantityField() {
  const form = useForm({ defaultValues: { qty: 1 } });
  return (
    <form.Field
      name="qty"
      validators={{ onBlur: ({ value }) => (value < 1 ? "At least 1" : undefined) }}
    >
      {(field) => (
        <input
          type="number"
          defaultValue={field.state.value}
          onChange={(e) => field.handleChange(Number(e.target.value))}
        />
      )}
    </form.Field>
  );
}
```

The input is uncontrolled, so a `form.reset()` never reaches it, and with no `handleBlur` the
`onBlur` validator never runs.

## Good

```tsx
function QuantityField() {
  const form = useForm({ defaultValues: { qty: 1 } });
  return (
    <form.Field
      name="qty"
      validators={{ onBlur: ({ value }) => (value < 1 ? "At least 1" : undefined) }}
    >
      {(field) => (
        <input
          id={field.name}
          name={field.name}
          type="number"
          value={Number.isNaN(field.state.value) ? "" : field.state.value}
          onBlur={field.handleBlur}
          onChange={(e) => field.handleChange(e.target.valueAsNumber)}
        />
      )}
    </form.Field>
  );
}
```

## Notes

- `e.target.valueAsNumber` is `NaN` for an empty number input; keep the field `number` and let
  the validator reject `NaN`. Turning text into numbers inside a schema instead:
  `../../../zod/references/rules/schema-coercion-pitfalls.md`.
- A checkbox passes `e.target.checked`; a select passes `e.target.value`; a third-party component
  passes the value its `onChange` gives, converted to the field's type.
- `name={field.name}` matters for native `FormData` and for the server-side helpers; `id` ties a
  `<label htmlFor>` to the input.
- Seen on 1.33.6: `handleChange` (the same function as `setValue`) sets `isTouched` but not
  `isBlurred`; only `handleBlur` sets `isBlurred` and runs `onBlur` validators.
