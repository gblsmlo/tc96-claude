---
description: The two drift tests of the invoices contract, against its Drizzle table and its Elysia route with its refusal map, executed and each seen failing once.
---

# Example: the drift tests

Contract: `example-contract.md`. Executed on zod 4.6.7, drizzle-orm 0.45.4,
drizzle-zod 0.8.3, elysia 1.4.32, bun test 1.4.6, workspace names as paths.

## 1. Against the table

The table, `packages/infra/database/src/schemas/invoices.ts`:

```ts
import { integer, pgEnum, pgTable, serial, timestamp, uuid, varchar } from 'drizzle-orm/pg-core'

export const invoiceStatus = pgEnum('invoice_status', ['draft', 'issued', 'paid', 'cancelled'])

export const invoices = pgTable('invoices', {
  id: serial('id').primaryKey(),
  ownerId: uuid('owner_id').notNull(),
  title: varchar('title', { length: 120 }).notNull(),
  status: invoiceStatus('status').notNull().default('draft'),
  issuedAt: timestamp('issued_at', { withTimezone: true }),
  version: integer('version').notNull().default(0),
})
```

The test, `packages/infra/database/test/invoices.contract.test.ts`. Proof
4 of proofs.md.

```ts
import { describe, expect, expectTypeOf, test } from 'bun:test'
import { createSelectSchema, createUpdateSchema } from 'drizzle-zod'
import { z } from 'zod'
import { invoice, renameInvoiceBody } from '@acme/core-invoices/contract'
import { invoices } from '../src/schemas/invoices'

const row = createSelectSchema(invoices)
const update = createUpdateSchema(invoices)

const notColumns = [] as const
const wireFormat = { issuedAt: 'Date in the row, ISO string in the contract' } as const

describe('invoice answer against the invoices table', () => {
  test('every field is a column', () => {
    const columns = Object.keys(row.shape)
    const fields = Object.keys(invoice.shape).filter((key) => !(notColumns as readonly string[]).includes(key))
    expect(fields.filter((key) => !columns.includes(key))).toEqual([])
  })

  test('the shared fields have the same type', () => {
    type Shared = Exclude<keyof z.output<typeof invoice>, (typeof notColumns)[number] | keyof typeof wireFormat>
    expectTypeOf<Pick<z.output<typeof invoice>, Shared>>().toEqualTypeOf<Pick<z.output<typeof row>, Shared>>()
  })
})

describe('renameInvoiceBody against the invoices table', () => {
  test.each([
    ['the shortest title', 'R'],
    ['the longest title', 'x'.repeat(120)],
  ])('the table accepts %s', (_, title) => {
    const body = renameInvoiceBody.parse({ title, expectedVersion: 0 })
    expect(update.pick({ title: true }).safeParse({ title: body.title }).success).toBe(true)
  })
})
```

Seen failing once each:

| Drift | Caught by |
| --- | --- |
| the contract's `title` allows 130 characters, the column holds 120 | `the table accepts the longest title` fails at run time |
| the contract's `status` drops `'cancelled'` | `the shared fields have the same type` fails the type check |

`notColumns`: answer fields computed, not stored. `wireFormat`: fields
whose wire type differs by design (a `Date` column sent as an ISO string).
Each entry is a decision, read in review.

## 2. Against the route

The refusal map, `apps/api/src/features/invoices/invoices.refusals.ts`.
One status and one `reason` per refusal, as
[monorepo.md](../../../docs/data-flow/monorepo.md) § 5 sets them
(`DF-MONO-06`). The `switch` is exhaustive, so a refusal the contract adds
without a status fails the type check:

```ts
import type { Problem } from '@acme/core-shared/contract'
import type { RenameInvoiceRefusal } from '@acme/core-invoices/contract'

export function renameInvoiceProblem(refusal: RenameInvoiceRefusal): Problem & { status: 404 | 409 | 422 } {
  switch (refusal.refusal) {
    case 'not_found':
      return { type: 'about:blank', title: 'Not found', status: 404 }
    case 'conflict':
      return { type: 'about:blank', title: 'Conflict', status: 409, reason: 'version-conflict' }
    case 'invoice_cancelled':
      return { type: 'about:blank', title: 'Invoice cancelled', status: 422, reason: 'invoice-cancelled' }
  }
}
```

The route, `apps/api/src/features/invoices/invoices.routes.ts`. It
validates with the contract, coerces `:id` and answers each refusal
through the map; a stub stands in for the use-case:

```ts
import { Elysia } from 'elysia'
import { z } from 'zod'
import { idempotencyKey, problem } from '@acme/core-shared/contract'
import { invoice, invoiceId, renameInvoiceBody, type Invoice, type RenameInvoiceRefusal } from '@acme/core-invoices/contract'
import { renameInvoiceProblem } from './invoices.refusals'

const renameInvoice = (id: number, title: string, expectedVersion: number): Invoice | RenameInvoiceRefusal => {
  if (id === 404) return { refusal: 'not_found' }
  if (id === 409) return { refusal: 'conflict' }
  if (id === 410) return { refusal: 'invoice_cancelled' }
  return { id, title, status: 'draft', issuedAt: null, version: expectedVersion + 1 }
}

export const invoicesRoutes = new Elysia().post(
  '/invoices/:id/rename',
  ({ params, body, status }) => {
    const result = renameInvoice(params.id, body.title, body.expectedVersion)
    if (!('refusal' in result)) return result
    const answer = renameInvoiceProblem(result)
    return status(answer.status, answer)
  },
  {
    params: z.object({ id: z.coerce.number().pipe(invoiceId) }),
    headers: z.object({ 'idempotency-key': idempotencyKey }),
    body: renameInvoiceBody,
    response: { 200: invoice, 404: problem, 409: problem, 422: problem },
  },
)
```

The test, `apps/api/src/features/invoices/invoices.routes.test.ts`. Proof
5 of proofs.md.

```ts
import { describe, expect, test } from 'bun:test'
import { problem } from '@acme/core-shared/contract'
import { invoice } from '@acme/core-invoices/contract'
import { invoicesRoutes } from './invoices.routes'

const rename = (id: number, body: unknown) =>
  invoicesRoutes.handle(
    new Request(`http://api.test/invoices/${id}/rename`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'idempotency-key': crypto.randomUUID() },
      body: JSON.stringify(body),
    }),
  )

const valid = { title: 'Rent', expectedVersion: 0 }

describe('POST /invoices/:id/rename answers in the contract', () => {
  test('200 parses with invoice', async () => {
    const res = await rename(1, valid)
    expect(res.status).toBe(200)
    expect(invoice.safeParse(await res.json()).success).toBe(true)
  })

  test.each([
    ['not_found', 404, 404, undefined],
    ['conflict', 409, 409, 'version-conflict'],
    ['invoice_cancelled', 410, 422, 'invoice-cancelled'],
  ])('%s answers its status and reason', async (_, id, status, reason) => {
    const res = await rename(id, valid)
    expect(res.status).toBe(status)
    const body = problem.parse(await res.json())
    expect(body.reason).toBe(reason)
  })

  test('a body the contract refuses is a 422 with no reason', async () => {
    const res = await rename(1, { title: '', expectedVersion: 0 })
    expect(res.status).toBe(422)
    expect((await res.json()).reason).toBeUndefined()
  })
})
```

Seen failing once each:

| Drift | Caught by |
| --- | --- |
| the map answers `conflict` with `reason: 'conflict'` | `conflict answers its status and reason` fails at run time |
| the map loses the `invoice_cancelled` case | the type check: the function lacks an ending return |

A body the contract refuses is Elysia's own 422, with no `reason`: the
failure `invalid` of Data Flow, never field errors from the server.

---

## References

- [example-contract.md](example-contract.md)
