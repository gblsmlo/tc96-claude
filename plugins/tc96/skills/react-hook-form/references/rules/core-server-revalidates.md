---
id: RHF-CORE-05
title: Treat client validation as UX; the server parses the same schema again
since: "7.0"
docs:
  - https://react-hook-form.com/docs/useform#resolver
---

# Treat client validation as UX; the server parses the same schema again

The resolver runs in the browser, where the user controls the code and the
request. It improves feedback and guarantees nothing: a request can skip the
form entirely. The handler that receives the data parses it with the same
schema and authorizes it, as `../../../zod/references/rules/parse-at-boundary.md`
says.

## Bad

```ts
const invoiceSchema = z.object({ customerId: z.uuid(), amountCents: z.int().positive() });
type Invoice = z.output<typeof invoiceSchema>;
declare function insertInvoice(invoice: Invoice): Promise<void>;

// the form validated, so the handler trusts the body
export async function createInvoice(body: unknown) {
  await insertInvoice(body as Invoice);
}
```

## Good

```ts
const invoiceSchema = z.object({ customerId: z.uuid(), amountCents: z.int().positive() });
type Invoice = z.output<typeof invoiceSchema>;
declare function insertInvoice(invoice: Invoice): Promise<void>;

export async function createInvoice(body: unknown) {
  const parsed = invoiceSchema.safeParse(body);
  if (!parsed.success) return { ok: false as const, issues: parsed.error.issues };
  await insertInvoice(parsed.data);
  return { ok: true as const };
}
```

The form and the handler import one schema; the handler's result comes back
to the form through `err-server-error-setError.md`.

## Notes

- Alias of the React rule that a server function validates and authorizes at
  its boundary (`REACT-RSC-06`); cite that one when the finding is not about
  a form.
- Authorization (may this user write this invoice) is never in the schema.
