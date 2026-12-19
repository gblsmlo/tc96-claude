---
description: A whole contract for one capability (invoices) and its schema and type tests, executed on zod 4.6.7 and bun 1.4.
---

# Example: the invoices contract

Executed on zod 4.6.7, bun test 1.4.6 and a strict `tsc --noEmit`, with
relative paths in place of the workspace names `@acme/core-shared/contract`
and `@acme/core-invoices/contract`. The drift tests of the same contract
are in `example-drift.md`. The refusals follow
[Data Flow](../../../docs/data-flow/README.md) § 3; their statuses are the
API's ([monorepo.md](../../../docs/data-flow/monorepo.md) § 5).

## 1. The shared kernel's contract

`packages/core/shared/src/shared.contract.ts`, exported as `"./contract"`.
Written once per API; each capability reuses it.

```ts
import { z } from 'zod'

export const problem = z.object({
  type: z.string(),
  title: z.string(),
  status: z.number().int().min(400).max(599),
  reason: z.string().optional(),
  detail: z.string().optional(),
  instance: z.string().optional(),
})

export const idempotencyKey = z.uuid()
export const version = z.number().int().nonnegative()

export type Problem = z.output<typeof problem>
```

## 2. The capability's contract

`packages/core/invoices/src/invoices.contract.ts`, exported as
`"./contract"`. Two commands: list invoices (a query and a page) and rename
one (a body, a version, three refusals).

```ts
import { z } from 'zod'
import { version } from '@acme/core-shared/contract'

export const invoiceId = z.number().int().positive()

export const invoice = z.object({
  id: invoiceId,
  title: z.string().trim().min(1).max(120),
  status: z.enum(['draft', 'issued', 'paid', 'cancelled']),
  issuedAt: z.iso.datetime().nullable(),
  version,
})

export const listInvoicesQuery = z.object({
  page: z.number().int().min(1).default(1),
  status: invoice.shape.status.optional(),
})

export const invoicePage = z.object({
  items: z.array(invoice),
  total: z.number().int().nonnegative(),
  hasMore: z.boolean(),
})

export const renameInvoiceBody = z.strictObject({
  title: invoice.shape.title,
  expectedVersion: version,
})

export const renameInvoiceRefusal = z.discriminatedUnion('refusal', [
  z.object({ refusal: z.literal('not_found') }),
  z.object({ refusal: z.literal('conflict') }),
  z.object({ refusal: z.literal('invoice_cancelled') }),
  
])

export type Invoice = z.output<typeof invoice>
export type ListInvoicesQuery = z.output<typeof listInvoicesQuery>
export type ListInvoicesQueryInput = z.input<typeof listInvoicesQuery>
export type InvoicePage = z.output<typeof invoicePage>
export type RenameInvoiceBody = z.output<typeof renameInvoiceBody>
export type RenameInvoiceRefusal = z.output<typeof renameInvoiceRefusal>
```

What each part shows:

| Line | Shows | Decided in |
| --- | --- | --- |
| `title: invoice.shape.title` | the input reuses the answer's field, so they cannot disagree | shape.md § 2 |
| `z.strictObject` | a body with a server-owned field (`status`) is refused | shape.md § 2 |
| `page: z.number()...default(1)` | the contract states the value; the route coerces the string | Schema First § 6 |
| `issuedAt: z.iso.datetime()` | a date travels as an ISO string | shape.md § 2 |
| `renameInvoiceRefusal` | the closed list of refusals the use-case may return: `not_found` (AC "without learning whether it exists"), `conflict`, one business refusal | shape.md § 4 |
| no status, no `validationProblem` | the status and `reason` of each refusal are the API's refusal map; invalid input is the failure `invalid`, with no body of its own | shape.md § 4 |
| `ListInvoicesQueryInput` | exported because the default makes input and output differ | shape.md § 5 |

## 3. Its schema and type tests

`packages/core/invoices/src/invoices.contract.test.ts`. Proofs 1 and 2 of
proofs.md.

```ts
import { describe, expect, expectTypeOf, test } from 'bun:test'
import { z } from 'zod'
import { invoice, listInvoicesQuery, renameInvoiceBody, renameInvoiceRefusal } from './invoices.contract'

describe('renameInvoiceBody', () => {
  test.each([
    ['a title', { title: 'Rent', expectedVersion: 0 }],
    ['120 characters', { title: 'x'.repeat(120), expectedVersion: 3 }],
  ])('accepts %s', (_, value) => {
    expect(renameInvoiceBody.safeParse(value).success).toBe(true)
  })

  test.each([
    ['an empty title', { title: '   ', expectedVersion: 0 }, ['title']],
    ['121 characters', { title: 'x'.repeat(121), expectedVersion: 0 }, ['title']],
    ['a negative version', { title: 'Rent', expectedVersion: -1 }, ['expectedVersion']],
    ['a server-owned field', { title: 'Rent', expectedVersion: 0, status: 'paid' }, []],
  ])('refuses %s', (_, value, path) => {
    const result = renameInvoiceBody.safeParse(value)
    expect(result.success).toBe(false)
    expect(result.error?.issues[0]?.path).toEqual(path)
  })

  test('trims the title', () => {
    expect(renameInvoiceBody.parse({ title: '  Rent ', expectedVersion: 0 }).title).toBe('Rent')
  })
})

describe('listInvoicesQuery', () => {
  test('fills the first page', () => {
    expect(listInvoicesQuery.parse({})).toEqual({ page: 1 })
  })
})

describe('renameInvoiceRefusal', () => {
  test.each(['not_found', 'conflict', 'invoice_cancelled'])('accepts %s', (refusal) => {
    expect(renameInvoiceRefusal.safeParse({ refusal }).success).toBe(true)
  })

  test('refuses a refusal outside the list', () => {
    expect(renameInvoiceRefusal.safeParse({ refusal: 'forbidden' }).success).toBe(false)
  })
})

test('types', () => {
  expectTypeOf<z.output<typeof invoice>>().toEqualTypeOf<{
    id: number
    title: string
    status: 'draft' | 'issued' | 'paid' | 'cancelled'
    issuedAt: string | null
    version: number
  }>()
  expectTypeOf<z.input<typeof listInvoicesQuery>>().toEqualTypeOf<{
    page?: number | undefined
    status?: 'draft' | 'issued' | 'paid' | 'cancelled' | undefined
  }>()
  expectTypeOf<z.output<typeof listInvoicesQuery>>().toEqualTypeOf<{
    page: number
    status?: 'draft' | 'issued' | 'paid' | 'cancelled' | undefined
  }>()
  expectTypeOf<z.output<typeof renameInvoiceRefusal>>().toEqualTypeOf<
    { refusal: 'not_found' } | { refusal: 'conflict' } | { refusal: 'invoice_cancelled' }
  >()
})
```

Seen failing once: `invoice_cancelled` dropped from `renameInvoiceRefusal`
fails `accepts invoice_cancelled` at run time, and the type check where the
refusal map and the use-case still return it.

---

## References

- [example-drift.md](example-drift.md)
