---
id: TSF-VAL-01
title: Validate with one Zod schema on the form, not a copy per field
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/validation
  - https://standardschema.dev
---

# Validate with one Zod schema on the form, not a copy per field

TanStack Form accepts any Standard Schema (Zod 4 included) wherever it accepts a validator
function. Passed to the form's `validators`, one schema checks every field and routes each issue to
the field its `path` names. Re-declaring the same checks per field (`z.string().min(1)` on each
`form.Field`) leaves two sources for one rule: the server keeps the shared schema, the form keeps
its copies, and they drift.

## Bad

```tsx
function ContactForm() {
  const form = useForm({
    defaultValues: { name: "", email: "" },
    onSubmit: async ({ value }) => console.log(value),
  });
  return (
    <>
      <form.Field name="name" validators={{ onChange: z.string().min(1, { error: "Required" }) }}>
        {(field) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
      </form.Field>
      <form.Field name="email" validators={{ onChange: z.email() }}>
        {(field) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}
      </form.Field>
    </>
  );
}
```

## Good

```tsx
export const contactSchema = z.object({
  name: z.string().min(1, { error: "Required" }),
  email: z.email({ error: "Enter a valid email" }),
});

const emptyContact: z.input<typeof contactSchema> = { name: "", email: "" };

function ContactForm() {
  const form = useForm({
    defaultValues: emptyContact,
    validators: { onChange: contactSchema },
    onSubmit: async ({ value }) => console.log(value),
  });
  return (
    <>
      <form.Field name="name">
        {(field) => <input value={field.state.value} onBlur={field.handleBlur} onChange={(e) => field.handleChange(e.target.value)} />}
      </form.Field>
      <form.Field name="email">
        {(field) => <input value={field.state.value} onBlur={field.handleBlur} onChange={(e) => field.handleChange(e.target.value)} />}
      </form.Field>
    </>
  );
}
```

The same `contactSchema` is the one the server parses; the form adds no rule of its own.

## Notes

- A field-level validator is for what the schema cannot do for one field: an async check against
  the server (`val-async-debounce.md`), or a check that only this screen needs.
- A field validator and the form schema reporting on the same field for the same event show only
  the field's error (`../validation.md § What a validator returns`).
- Which event runs the schema (`onChange`, `onBlur`, `onSubmit`, `onDynamic`):
  `val-timing.md`. The issues it stores are objects: `field-error-display.md`.
- Zod 3.24 or later and Zod 4 implement Standard Schema; which Zod API a file is on:
  `../../../zod/references/project.md § 1`.
- Cross-field checks go on the object with a `path`: `../../../zod/references/rules/refine-cross-field.md`.
