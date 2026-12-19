---
id: RHF-STEP-01
title: Give each wizard step its own useForm and schema, unless a cross-step rule must warn early
since: "7.0"
docs:
  - https://react-hook-form.com/advanced-usage#WizardFormFunnel
  - https://react-hook-form.com/docs/useform/trigger
---

# Give each wizard step its own useForm and schema, unless a cross-step rule must warn early

One `useForm` with the full schema for a wizard runs the whole schema on
every validation, so step 1 can carry errors of fields from step 3, and
`isValid` describes the whole wizard, so a "Next" button bound to it never
enables. One form per step gives each step its own schema, `isValid` and
`handleSubmit`, which becomes the "Next" button.

## Bad

```tsx
const quoteSchema = z.object({
  customer: z.object({ name: z.string().min(2), email: z.email() }),
  items: z.array(z.object({ description: z.string().min(1) })).min(1),
});

function QuoteWizard() {
  const { register, formState: { isValid } } = useForm({
    resolver: zodResolver(quoteSchema),
    mode: "onTouched",
    defaultValues: { customer: { name: "", email: "" }, items: [] },
  });
  return (
    <form>
      <input {...register("customer.name")} />
      <input {...register("customer.email")} />
      <button disabled={!isValid}>Next</button>
    </form>
  );
}
```

`items` has no row on step 1, so `isValid` stays `false`.

## Good

```tsx
const customerStepSchema = z.object({ customer: z.object({ name: z.string().min(2), email: z.email() }) });
type CustomerStep = z.output<typeof customerStepSchema>;

function CustomerStepForm({ data, onNext }: { data: Partial<CustomerStep>; onNext: (step: CustomerStep) => void }) {
  const { register, handleSubmit, formState: { isValid } } = useForm({
    resolver: zodResolver(customerStepSchema),
    mode: "onTouched",
    defaultValues: { customer: { name: "", email: "" } },
    values: data.customer ? { customer: data.customer } : undefined,
  });
  return (
    <form onSubmit={handleSubmit(onNext)}>
      <input {...register("customer.name")} />
      <input {...register("customer.email")} />
      <button disabled={!isValid}>Next</button>
    </form>
  );
}
```

## Notes

- The exception: a rule across steps that must warn before the last step
  (a company customer needs an invoice address entered two steps later).
  Then keep one form, advance with `await trigger([...stepFields])`, and
  show only the step's errors (`step-filter-errors.md`).
- The step schemas compose into the full one (`val-derive-form-type.md`);
  the steps' data lives outside the forms (`step-accumulator.md`) and is
  validated whole at the end (`step-validate-whole.md`).
- Which step the user is on is navigation state; keeping it in the URL is the
  router's concern.
