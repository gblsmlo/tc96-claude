---
id: TSF-CORE-01
title: Type defaultValues from one declared type, never a cast
since: "1.0"
docs:
  - https://tanstack.com/form/latest/docs/framework/react/guides/basic-concepts
  - https://tanstack.com/form/latest/docs/philosophy
---

# Type defaultValues from one declared type, never a cast

`useForm` infers the form's whole type from `defaultValues`: every field `name`, every
`field.state.value`, every `handleChange` argument and the `value` of `onSubmit`. A cast such as
`{} as InvoiceDraft` satisfies the compiler while the keys are missing at runtime, so inputs start
uncontrolled and `field.state.value.map` throws. A literal like `{ customerId: null, lines: [] }`
infers `null` and `never[]`, so the right values no longer type-check. Declare the type once (from
the schema when there is one) and give every key a real starting value.

## Bad

```tsx
type InvoiceDraft = { customerId: string; dueDate: string; lines: { sku: string; qty: number }[] };

function InvoiceForm() {
  const form = useForm({
    defaultValues: {} as InvoiceDraft, // compiles; every field is undefined at runtime
    onSubmit: async ({ value }) => console.log(value),
  });
  return (
    <form.Field name="lines" mode="array">
      {(field) => <p>{field.state.value.length} lines</p>}
    </form.Field>
  );
}
```

`field.state.value` is `undefined`, so `.length` throws on the first render.

## Good

```tsx
const invoiceSchema = z.object({
  customerId: z.string().min(1, { error: "Pick a customer" }),
  dueDate: z.iso.date({ error: "Pick a due date" }),
  lines: z.array(z.object({ sku: z.string().min(1), qty: z.int().positive() })).min(1),
});

type InvoiceDraft = z.input<typeof invoiceSchema>;

const emptyInvoice: InvoiceDraft = { customerId: "", dueDate: "", lines: [] };

function InvoiceForm() {
  const form = useForm({
    defaultValues: emptyInvoice,
    validators: { onSubmit: invoiceSchema },
    onSubmit: async ({ value }) => console.log(value),
  });
  return (
    <form.Field name="lines" mode="array">
      {(field) => <p>{field.state.value.length} lines</p>}
    </form.Field>
  );
}
```

The form type is the schema's input type; a field name or a value of the wrong type fails the
type check.

## Notes

- Use `z.input<typeof schema>`, not `z.infer`, for the form's values: the form holds what the user
  typed, before any transform (`val-parse-on-submit.md`). Which helper gives which side:
  `../../../zod/references/rules/parse-infer-types.md`.
- A field the user may leave empty gets an empty value of its own type (`""`, `0`, `[]`) or a
  declared `| null`; never `undefined` as a starting value of a controlled input.
- Checked on 1.33.6: a schema in `validators` that types a key differently, or lacks a key the
  form has, is a type error; a schema key the form lacks compiles and fails at runtime on a field
  nobody renders. Deriving the type from the schema, as above, rules out both.
- The docs require `strict: true` and TypeScript 5.4 or later for these types (`../project.md § 2`).
