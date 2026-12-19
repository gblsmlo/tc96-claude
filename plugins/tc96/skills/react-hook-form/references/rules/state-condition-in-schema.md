---
id: RHF-STATE-11
title: Put the condition of a conditional field in the schema too
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform/unregister
---

# Put the condition of a conditional field in the schema too

The docs state `unregister` does not affect schema validation. A field the
UI hides but the schema still requires keeps the form invalid, with an error
on a field the user cannot see or fill. The condition lives in the schema;
a discriminated union also removes the impossible combination from the
output type (`../../../zod/references/rules/schema-discriminated-union.md`).

## Bad

```tsx
const orderSchema = z.object({ gift: z.boolean(), giftMessage: z.string().min(1) });
```

## Good

```tsx
const orderSchema = z.discriminatedUnion("gift", [
  z.object({ gift: z.literal(false) }),
  z.object({ gift: z.literal(true), giftMessage: z.string().min(1, { error: "Write a message" }) }),
]);
type Order = z.output<typeof orderSchema>;
```

## Notes

- The form side of the same field: `state-unregister-hidden-field.md`.
- With a union schema, keep `defaultValues` for every field of every branch
  (`core-default-values.md`); type the form with `z.input` of the schema.
