---
id: TSF-CORE-02
title: Share a form's options with formOptions at module scope
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/basic-concepts
  - https://tanstack.com/form/latest/docs/reference/functions/formOptions
---

# Share a form's options with formOptions at module scope

A form whose values, schema and defaults are needed in more than one place (the create page and
the edit dialog, a parent and a `withForm` child, a test) needs one source for them. Copies drift:
one copy gets a new field and a default, the other still submits without it. `formOptions` returns
the options object with its types intact, so every consumer spreads the same one.

## Bad

```tsx
function CreateCustomer() {
  const form = useForm({
    defaultValues: { name: "", email: "" },
    validators: { onSubmit: z.object({ name: z.string().min(1), email: z.email() }) },
    onSubmit: async ({ value }) => console.log("create", value),
  });
  return <form.Field name="name">{(field) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}</form.Field>;
}

function EditCustomerDialog() {
  const form = useForm({
    defaultValues: { name: "", email: "", phone: "" }, // a third field was added here only
    validators: { onSubmit: z.object({ name: z.string().min(1), email: z.email(), phone: z.string() }) },
    onSubmit: async ({ value }) => console.log("update", value),
  });
  return <form.Field name="phone">{(field) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}</form.Field>;
}
```

Both components build their schema on every render, and the two shapes already differ.

## Good

```tsx
const customerSchema = z.object({ name: z.string().min(1), email: z.email(), phone: z.string() });

type CustomerDraft = z.input<typeof customerSchema>;

const emptyCustomer: CustomerDraft = { name: "", email: "", phone: "" };

export const customerFormOptions = formOptions({
  defaultValues: emptyCustomer,
  validators: { onSubmit: customerSchema },
});

function CreateCustomer() {
  const form = useForm({
    ...customerFormOptions,
    onSubmit: async ({ value }) => console.log("create", value),
  });
  return <form.Field name="phone">{(field) => <input value={field.state.value} onChange={(e) => field.handleChange(e.target.value)} />}</form.Field>;
}
```

The edit dialog spreads `customerFormOptions` too and passes its own `onSubmit`; a `withForm`
child spreads it to get its types (`../composition.md § withForm`).

## Notes

- Keep `onSubmit` out of the shared options when each consumer saves differently; keep in them
  only what every consumer must agree on.
- The schema is built once at module scope: `../../../zod/references/rules/perf-module-scope.md`.
- Where the options file lives in a feature is `react-structure`'s decision, not this rule's.
