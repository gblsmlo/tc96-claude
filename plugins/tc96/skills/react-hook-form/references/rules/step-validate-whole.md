---
id: RHF-STEP-04
title: Parse the accumulated wizard data with the full schema before sending
since: "7.0"
docs:
  - https://react-hook-form.com/advanced-usage#WizardFormFunnel
---

# Parse the accumulated wizard data with the full schema before sending

Each step validated a fragment. The accumulator is `Partial` by type, a user
can reach the last step by a path you did not plan, and rules across steps
live only on the full schema. Parse the merged data with it before the
request; on failure, send the user to the first step with an issue.

## Bad

```tsx
const quoteSchema = z.object({ name: z.string().min(2), items: z.array(z.object({ sku: z.string() })).min(1) });
type Quote = z.output<typeof quoteSchema>;
declare function createQuote(quote: Quote): Promise<void>;

async function send(draft: Partial<Quote>) {
  await createQuote(draft as Quote);
}
```

## Good

```tsx
const quoteSchema = z.object({ name: z.string().min(2), items: z.array(z.object({ sku: z.string() })).min(1) });
type Quote = z.output<typeof quoteSchema>;
declare function createQuote(quote: Quote): Promise<void>;

const stepOf: Record<string, number> = { name: 0, items: 1 };

async function send(draft: Partial<Quote>, goToStep: (step: number) => void) {
  const parsed = quoteSchema.safeParse(draft);
  if (!parsed.success) {
    goToStep(Math.min(...parsed.error.issues.map((i) => stepOf[String(i.path[0])] ?? 0)));
    return;
  }
  await createQuote(parsed.data);
}
```

## Notes

- The server parses the same full schema again (`core-server-revalidates.md`).
