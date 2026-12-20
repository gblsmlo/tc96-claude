---
description: The canonical Drizzle ORM 0.x PostgreSQL code of the drizzle-transaction skill (a transaction that passes tx, a guarded write, a locked read then write, a refusal that rolls back, an idempotency key in the same transaction, the PGlite tests), each naming the DRZ-TX-* rules it applies.
---

# Drizzle transaction examples

The shape of the code the skill writes, checked on drizzle-orm 0.45.4,
drizzle-kit 0.31.11 and PGlite 0.6.3 with `tsc`, `drizzle-kit generate` and
`bun test`. It uses the schema of the drizzle-schema examples (`customers`,
`invoices`, `invoiceStatus`, `Db`, `testDb()`) plus one table, § 5. Names are
placeholders; the structure is what write mode copies and review mode compares
against. On the 1.x line keep the structure and write the 1.x API. A project
file that differs wins (step 1 of the skill).

## Contents

1. A transaction passes `tx`
2. A guarded write: the condition in the `where`
3. A locked read, then the write
4. Refusing: return before any write, throw after one
5. An idempotency key and the write in one transaction
6. The PGlite tests

## 1. A transaction passes `tx`

Rules: `DRZ-TX-03`, `DRZ-CORE-03`. Every data-access function takes the
database first, so a transaction hands its `tx` to the same function the app
calls with `db`. Inside the callback the outer `db` is never named: it would
run outside the transaction and nothing reports it. `src/invoices.tx.ts`
starts with:

```ts
import { and, eq } from 'drizzle-orm'
import { customers, idempotencyKeys, invoices } from './db/schema'
import type { Db } from './db/types'
import { Refused, type Result, toResult } from './result'

const invoiceColumns = { id: invoices.id, status: invoices.status, amountCents: invoices.amountCents }
```

```ts
export async function insertInvoice(db: Db, input: { tenantId: string; customerId: string; amountCents: number }) {
  const [invoice] = await db.insert(invoices).values(input).returning(invoiceColumns)
  return invoice!
}
```

```ts
export async function createCustomerWithInvoice(
  db: Db,
  input: { tenantId: string; name: string; amountCents: number },
) {
  return db.transaction(async (tx) => {
    const [customer] = await tx
      .insert(customers)
      .values({ name: input.name, tenantId: input.tenantId })
      .returning({ id: customers.id })
    return insertInvoice(tx, { tenantId: input.tenantId, customerId: customer!.id, amountCents: input.amountCents })
  })
}
```

## 2. A guarded write: the condition in the `where`

Rules: `DRZ-TX-05`, `DF-MONO-04`. The status the write relies on is part of
the `update` itself, and `returning()` says whether a row matched. No row
means the invoice is missing, in another tenant, or no longer `issued`: the
caller treats the three as one refusal. No transaction is needed for one
statement.

```ts
export async function markInvoicePaid(db: Db, input: { tenantId: string; invoiceId: string }) {
  const [paid] = await db
    .update(invoices)
    .set({ status: 'paid' })
    .where(and(eq(invoices.id, input.invoiceId), eq(invoices.tenantId, input.tenantId), eq(invoices.status, 'issued')))
    .returning(invoiceColumns)
  return paid ?? null
}
```

## 3. A locked read, then the write

Rules: `DRZ-TX-05`, `DRZ-TX-03`. When the new value is computed in code from
the row (here the amount minus a discount), the row is locked by the read, so
the check and the write see the same row. The lock and the write are in one
transaction and use `tx`.

```ts
export async function applyDiscount(
  db: Db,
  input: { tenantId: string; invoiceId: string; discountCents: number },
): Promise<Result<{ id: string; amountCents: number }>> {
  return toResult(() =>
    db.transaction(async (tx) => {
      const [invoice] = await tx
        .select({ status: invoices.status, amountCents: invoices.amountCents })
        .from(invoices)
        .where(and(eq(invoices.id, input.invoiceId), eq(invoices.tenantId, input.tenantId)))
        .for('update')
      if (!invoice || invoice.status !== 'draft' || invoice.amountCents < input.discountCents) throw new Refused()
      const [updated] = await tx
        .update(invoices)
        .set({ amountCents: invoice.amountCents - input.discountCents })
        .where(eq(invoices.id, input.invoiceId))
        .returning({ id: invoices.id, amountCents: invoices.amountCents })
      return updated!
    }),
  )
}
```

## 4. Refusing: return before any write, throw after one

Rules: `DRZ-TX-03`, `DF-MONO-05`. Rolling back is how a refusal after a write
stays atomic: the callback throws, the transaction rolls back and the original
error reaches the caller. `toResult` turns that one error into the typed
refusal the contract declares; any other error is not caught. A refusal before
the first write may simply return. How the API maps `conflict` to a status is
`DF-MONO-06`; the rollback API itself is in the Drizzle docs.

`src/result.ts`:

```ts
export type Result<T> = { ok: true; value: T } | { ok: false; reason: 'conflict' }

export class Refused extends Error {
  constructor() {
    super('conflict')
  }
}

export async function toResult<T>(run: () => Promise<T>): Promise<Result<T>> {
  try {
    return { ok: true, value: await run() }
  } catch (error) {
    if (error instanceof Refused) return { ok: false, reason: 'conflict' }
    throw error
  }
}
```

All or nothing:

```ts
export async function payInvoices(db: Db, input: { tenantId: string; invoiceIds: string[] }) {
  return toResult(() =>
    db.transaction(async (tx) => {
      for (const invoiceId of input.invoiceIds) {
        const paid = await markInvoicePaid(tx, { tenantId: input.tenantId, invoiceId })
        if (!paid) throw new Refused()
      }
      return input.invoiceIds.length
    }),
  )
}
```

## 5. An idempotency key and the write in one transaction

Rules: `DRZ-TX-05`, `DF-MONO-05`. The key is claimed by an insert that
conflicts when it is already there, scoped to the actor by the primary key. A
repeated key returns without writing; a refused write throws, so the key goes
with it and the retry is not blocked. Added to `src/db/schema.ts` (also
`primaryKey` in the `drizzle-orm/pg-core` import), then `generate`:

```ts
export const idempotencyKeys = pgTable(
  'idempotency_keys',
  {
    actorId: uuid().notNull(),
    key: text().notNull(),
    invoiceId: uuid()
      .notNull()
      .references(() => invoices.id, { onDelete: 'cascade' }),
    ...timestamps,
  },
  (t) => [primaryKey({ columns: [t.actorId, t.key] }), index().on(t.invoiceId)],
)
```

```ts
export async function payInvoiceOnce(
  db: Db,
  input: { tenantId: string; actorId: string; key: string; invoiceId: string },
) {
  return toResult(() =>
    db.transaction(async (tx) => {
      const [claimed] = await tx
        .insert(idempotencyKeys)
        .values({ actorId: input.actorId, key: input.key, invoiceId: input.invoiceId })
        .onConflictDoNothing()
        .returning({ key: idempotencyKeys.key })
      if (!claimed) return { replayed: true }
      const paid = await markInvoicePaid(tx, { tenantId: input.tenantId, invoiceId: input.invoiceId })
      if (!paid) throw new Refused()
      return { replayed: false }
    }),
  )
}
```

## 6. The PGlite tests

Step 4 of the skill. PGlite runs one connection, so two concurrent writers
cannot be shown here: these tests prove that the guarded write refuses a stale
status and that a refusal rolls everything back, not that two requests do not
race. That part is `DF-MONO-04`'s integration test against a real PostgreSQL
pool. `test/invoices.tx.test.ts`:

```ts
import { expect, test } from 'bun:test'
import { count, eq } from 'drizzle-orm'
import { customers, idempotencyKeys, invoices } from '../src/db/schema'
import {
  applyDiscount,
  createCustomerWithInvoice,
  insertInvoice,
  markInvoicePaid,
  payInvoiceOnce,
  payInvoices,
} from '../src/invoices.tx'
import { testDb } from './db'

async function seed(status: 'draft' | 'issued' | 'paid' = 'issued', amountCents = 1000) {
  const db = await testDb()
  const tenantId = crypto.randomUUID()
  const [customer] = await db.insert(customers).values({ name: 'Ana', tenantId }).returning()
  const invoice = await insertInvoice(db, { tenantId, customerId: customer!.id, amountCents })
  await db.update(invoices).set({ status }).where(eq(invoices.id, invoice.id))
  return { db, tenantId, customerId: customer!.id, invoiceId: invoice.id }
}

test('a failed second insert rolls back the first one', async () => {
  const { db, tenantId } = await seed()
  await expect(createCustomerWithInvoice(db, { tenantId, name: 'Bia', amountCents: 2 ** 40 })).rejects.toThrow()
  const [{ n }] = await db.select({ n: count() }).from(customers).where(eq(customers.name, 'Bia'))
  expect(n).toBe(0)
  const created = await createCustomerWithInvoice(db, { tenantId, name: 'Cris', amountCents: 50 })
  expect(created.amountCents).toBe(50)
})

test('the guarded write marks an issued invoice paid once and refuses a stale status', async () => {
  const { db, tenantId, invoiceId } = await seed('issued')
  expect((await markInvoicePaid(db, { tenantId, invoiceId }))?.status).toBe('paid')
  expect(await markInvoicePaid(db, { tenantId, invoiceId })).toBeNull()
})

test('the guarded write refuses a draft and another tenant, and leaves the row as it was', async () => {
  const { db, tenantId, invoiceId } = await seed('draft')
  expect(await markInvoicePaid(db, { tenantId, invoiceId })).toBeNull()
  expect(await markInvoicePaid(db, { tenantId: crypto.randomUUID(), invoiceId })).toBeNull()
  const [row] = await db.select().from(invoices).where(eq(invoices.id, invoiceId))
  expect(row!.status).toBe('draft')
})

test('the locked read-then-write applies a discount and refuses one larger than the amount', async () => {
  const { db, tenantId, invoiceId } = await seed('draft', 1000)
  expect(await applyDiscount(db, { tenantId, invoiceId, discountCents: 300 })).toEqual({
    ok: true,
    value: { id: invoiceId, amountCents: 700 },
  })
  expect(await applyDiscount(db, { tenantId, invoiceId, discountCents: 701 })).toEqual({ ok: false, reason: 'conflict' })
})

test('paying several invoices is all or nothing', async () => {
  const { db, tenantId, customerId, invoiceId } = await seed('issued')
  const draft = await insertInvoice(db, { tenantId, customerId, amountCents: 10 })
  const result = await payInvoices(db, { tenantId, invoiceIds: [invoiceId, draft.id] })
  expect(result).toEqual({ ok: false, reason: 'conflict' })
  const [first] = await db.select().from(invoices).where(eq(invoices.id, invoiceId))
  expect(first!.status).toBe('issued')
})

test('the same key twice has one effect, and a refused write stores no key', async () => {
  const { db, tenantId, invoiceId } = await seed('issued')
  const actorId = crypto.randomUUID()
  const input = { tenantId, actorId, key: 'pay-1', invoiceId }
  expect(await payInvoiceOnce(db, input)).toEqual({ ok: true, value: { replayed: false } })
  expect(await payInvoiceOnce(db, input)).toEqual({ ok: true, value: { replayed: true } })

  const other = await seed('draft')
  const refused = await payInvoiceOnce(other.db, { ...input, tenantId: other.tenantId, key: 'pay-2', invoiceId: other.invoiceId })
  expect(refused).toEqual({ ok: false, reason: 'conflict' })
  const [{ n }] = await other.db.select({ n: count() }).from(idempotencyKeys)
  expect(n).toBe(0)
})
```
