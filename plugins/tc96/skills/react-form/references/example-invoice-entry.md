---
description: "Worked example: an invoice entry form with a conditional field and a cache-invalidating submit."
---

# Worked example — entering an invoice

Task: *"an invoice entry form — a currency amount, a due date, and a justification field
that only appears when the amount goes above R$ 10,000"*.

---

## Step 0 — triage

Three fields, **validation between them**, a **conditional field** and a submit that
**invalidates the cache**. It crosses the "one field with no validation" boundary: it needs a form library, and RHF
is the pick. Two of the five triggers named — recording that in one sentence is what invariant 1 of the contract asks for.

## The order of decisions, which is not the order of the JSX

**1. Schema first**, written as the `zod` skill says; the form's type derives from it (`../../react-hook-form/references/rules/val-derive-form-type.md`).
The amount arrives as text from the input. `z.coerce.number()` would turn `""` into `0`
(`../../zod/references/rules/schema-coercion-pitfalls.md`), so the string is checked before it is coerced
(`../../react-hook-form/references/rules/reg-coerce-dom-strings.md`). The rule **between** fields lives in the schema, with the issue on the
field to fix (`../../react-hook-form/references/rules/val-cross-field-refine.md`); with a resolver no `register` rule runs (`../../react-hook-form/references/rules/val-no-rules-with-resolver.md`):

```ts
import { z } from "zod";

const invoiceSchema = z
  .object({
    amount: z.string().trim().min(1, "Required").pipe(z.coerce.number<string>().positive()),
    dueDate: z.iso.date(),
    justification: z.string(),
  })
  .refine((value) => value.amount <= 10_000 || value.justification.trim() !== "", {
    error: "Required above R$ 10,000",
    path: ["justification"],
  });

type InvoiceInput = z.input<typeof invoiceSchema>;
type Invoice = z.output<typeof invoiceSchema>;
```

**2. `defaultValues` covering every field**, including the conditional one (`../../react-hook-form/references/rules/core-default-values.md`) —
`justification: ""`, not absent. With a transform or a coerce, `useForm` takes three generics
(`../../react-hook-form/references/rules/val-three-generics.md`): `useForm<InvoiceInput, unknown, Invoice>`.

**3. `mode`** — here `onBlur`, because validating on every keystroke in a currency field fights the
mask. It is a declared decision, not a default by omission (`../../react-hook-form/references/rules/val-mode.md`).

**4. Field by field.** `amount` and `dueDate` go through `register`; the currency selector is a
third-party controlled component, so `Controller` (the exception, not the rule: `../../react-hook-form/references/rules/core-register-or-controller.md`).

**5. Only then the submit's owner.** There is a cache to invalidate, so a TanStack Query mutation
(`RHF-BRIDGE-01`). `handleSubmit` hands the callback the schema's output; the expected failure is caught and
set as an error (`../../react-hook-form/references/rules/err-catch-expected.md`, `../../react-hook-form/references/rules/err-server-error-setError.md`):

```tsx
import { zodResolver } from "@hookform/resolvers/zod";
import { useForm } from "react-hook-form";
import type { z } from "zod";

// from step 1, in the same module
type InvoiceInput = { amount: string; dueDate: string; justification: string };
type Invoice = { amount: number; dueDate: string; justification: string };
declare const invoiceSchema: z.ZodType<Invoice, InvoiceInput>;

declare const createInvoice: { mutateAsync: (invoice: Invoice) => Promise<void> };
declare function isValidationError(error: unknown): error is { field: { amount: string } };

function InvoiceForm() {
  const { register, handleSubmit, setError } = useForm<InvoiceInput, unknown, Invoice>({
    resolver: zodResolver(invoiceSchema),
    mode: "onBlur",
    defaultValues: { amount: "", dueDate: "", justification: "" },
  });
  const onSubmit = handleSubmit(async (invoice) => {
    try {
      await createInvoice.mutateAsync(invoice); // mutateAsync throws: TSQ-MUT-04
    } catch (error) {
      if (isValidationError(error)) setError("amount", { message: error.field.amount });
      else setError("root.serverError", { message: "Failed to create" });
    }
  });
  return (
    <form onSubmit={onSubmit}>
      <input {...register("amount")} />
      <input type="date" {...register("dueDate")} />
    </form>
  );
}
```

The conditional field reads the amount in the **smallest component that needs it**, never with
`watch` at the root (`../../react-hook-form/references/rules/perf-no-root-watch.md`):

```tsx
import { useWatch } from "react-hook-form";

type InvoiceInput = { amount: string; dueDate: string; justification: string }; // from step 1

function Justification() {
  const amount = useWatch<InvoiceInput, "amount">({ name: "amount" });
  if (Number(amount) <= 10_000) return null;
  return <textarea name="justification" />; // defaultValues already covers it
}
```

## What these decisions prevented

| Decision | Alternative that hurts later | Rule |
| --- | --- | --- |
| a type derived from the schema | a hand-written type, diverging from the Zod one | `../../react-hook-form/references/rules/val-derive-form-type.md` |
| string check, then coerce | `z.coerce.number()` alone: an empty amount becomes `0` and passes | `../../zod/references/rules/schema-coercion-pitfalls.md` |
| a cross-field refine with `path` | a `validate` on the justification, which never runs under a resolver | `../../react-hook-form/references/rules/val-cross-field-refine.md`, `../../react-hook-form/references/rules/val-no-rules-with-resolver.md` |
| `defaultValues` on the conditional field | the field goes from uncontrolled to controlled mid-flight | `../../react-hook-form/references/rules/core-default-values.md` |
| one owner of the submit | `<form action>` **and** `onSubmit` together: the order stops being yours | `RHF-BRIDGE-01` |
| `try/catch` around `mutateAsync` | an unhandled rejection, and the form stuck in `isSubmitting` | `TSQ-MUT-04` |
| an expected error through `setError` | throwing from the `onSubmit` to the Error Boundary | `REACT-ASYNC-09` |
| `useWatch` in the child | `watch` at the root: a re-render of the whole form on every keystroke | `../../react-hook-form/references/rules/perf-no-root-watch.md` |
| a single waiting state | `disabled={isSubmitting \|\| isPending}` | `submission-owner.md` |

## What stays outside the form library

- What creating the invoice made stale in the cache is the **mutation's** decision: `tanstack-query`.
- **Optimism**, if any, belongs to the mutation with a snapshot and a rollback (`RHF-BRIDGE-04`), never to the form.
- Client validation here is UX; the server revalidates and authorizes (`REACT-RSC-06`).
