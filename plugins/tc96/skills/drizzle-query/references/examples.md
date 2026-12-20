---
description: The canonical Drizzle ORM 0.x PostgreSQL code of the drizzle-query skill (a filtered list, a relational read, raw sql with bound parameters, clearing a field, guarded update and delete, an upsert, a batch insert, and the PGlite tests), each naming the DRZ-* rules it applies.
---

# Drizzle query examples

The shape of the code the skill writes, checked on drizzle-orm 0.45.4 and
PGlite 0.6.3 with `tsc --noEmit` and `bun test`, on the schema of the
drizzle-schema examples (`customers`, `invoices`, `invoiceStatus`, `Db`,
`testDb()`) plus one nullable column, `note: text()` on `invoices`, added by a
migration (`ALTER TABLE "invoices" ADD COLUMN "note" text;`). Names are
placeholders; the structure is what the skill copies. On the 1.x line the
relational `where` and the relations change (Drizzle guide § 3): keep the
structure, write the 1.x API. A project file that differs wins (step 1 of the
skill).

## Contents

1. A filtered list
2. A relational read
3. Raw `sql` with bound parameters
4. Clearing a field
5. A guarded update and delete
6. An upsert
7. A batch insert
8. Tests on PGlite

## 1. A filtered list

Rules: `DRZ-CORE-03` (cited), `DRZ-QUERY-02`. The database first, one typed
input object, explicit columns. Each optional filter is `undefined` when
absent and `and()` skips it; the tenant filter is never optional.
`src/invoices.list.ts`:

```ts
import { and, eq } from 'drizzle-orm'
import { invoiceStatus, invoices } from './db/schema'
import type { Db } from './db/types'

export async function listInvoices(
  db: Db,
  input: {
    tenantId: string
    customerId?: string
    status?: (typeof invoiceStatus.enumValues)[number]
  },
) {
  return db
    .select({ id: invoices.id, status: invoices.status, amountCents: invoices.amountCents })
    .from(invoices)
    .where(
      and(
        eq(invoices.tenantId, input.tenantId),
        input.customerId ? eq(invoices.customerId, input.customerId) : undefined,
        input.status ? eq(invoices.status, input.status) : undefined,
      ),
    )
}
```

## 2. A relational read

Rules: `DRZ-CORE-03` (cited). A parent with its children is one
`db.query.<table>.findFirst` or `findMany` with `with`, never a loop that
queries per row. The `where` callback takes its operators as an argument on
the 0.x line. `src/customer.read.ts`:

```ts
import type { Db } from './db/types'

export async function getCustomerWithInvoices(db: Db, input: { tenantId: string; customerId: string }) {
  return db.query.customers.findFirst({
    columns: { id: true, name: true },
    where: (c, { and, eq }) => and(eq(c.tenantId, input.tenantId), eq(c.id, input.customerId)),
    with: {
      invoices: { columns: { id: true, status: true, amountCents: true } },
    },
  })
}
```

## 3. Raw `sql` with bound parameters

Rules: `DRZ-QUERY-02`. A value goes into the `sql` template as an
interpolation (`${term}`), which becomes a bound parameter; the `%` wildcards
are added to the value, not to the template. Never `sql.raw(...)` or string
concatenation with a value. `src/customer.search.ts`:

```ts
import { and, eq, sql } from 'drizzle-orm'
import { customers } from './db/schema'
import type { Db } from './db/types'

export async function searchCustomers(db: Db, input: { tenantId: string; term: string }) {
  return db
    .select({ id: customers.id, name: customers.name })
    .from(customers)
    .where(and(eq(customers.tenantId, input.tenantId), sql`${customers.name} ilike ${`%${input.term}%`}`))
}
```

## 4. Clearing a field

Rules: `DRZ-QUERY-05`. `note` is `string | null`, required, so a caller cannot
leave it `undefined`; `set` receives it as is and writes the `null`.
`src/invoice.note.ts`:

```ts
import { and, eq } from 'drizzle-orm'
import { invoices } from './db/schema'
import type { Db } from './db/types'

export async function setInvoiceNote(
  db: Db,
  input: { tenantId: string; invoiceId: string; note: string | null },
) {
  const [row] = await db
    .update(invoices)
    .set({ note: input.note })
    .where(and(eq(invoices.tenantId, input.tenantId), eq(invoices.id, input.invoiceId)))
    .returning({ id: invoices.id })
  return row !== undefined
}
```

## 5. A guarded update and delete

Rules: `DRZ-QUERY-04`, `DRZ-TX-05` (cited, for a write that depends on a value
read earlier). Every `update` and `delete` carries a `where` with the tenant,
the id and the state it requires; `returning()` tells whether a row matched.
No row means not found or in another state, and the caller decides what to
answer. `src/invoice.guarded.ts`:

```ts
import { and, eq } from 'drizzle-orm'
import { invoices } from './db/schema'
import type { Db } from './db/types'

export async function markInvoicePaid(db: Db, input: { tenantId: string; invoiceId: string }) {
  const [row] = await db
    .update(invoices)
    .set({ status: 'paid' })
    .where(
      and(
        eq(invoices.tenantId, input.tenantId),
        eq(invoices.id, input.invoiceId),
        eq(invoices.status, 'issued'),
      ),
    )
    .returning({ id: invoices.id, status: invoices.status })
  return row
}

export async function deleteDraftInvoice(db: Db, input: { tenantId: string; invoiceId: string }) {
  const rows = await db
    .delete(invoices)
    .where(
      and(
        eq(invoices.tenantId, input.tenantId),
        eq(invoices.id, input.invoiceId),
        eq(invoices.status, 'draft'),
      ),
    )
    .returning({ id: invoices.id })
  return rows.length > 0
}
```

## 6. An upsert

Rules: `DRZ-QUERY-06`. One statement. `setWhere` keeps a conflicting row of
another tenant untouched, and `returning()` is empty then.
`src/customer.upsert.ts`:

```ts
import { eq } from 'drizzle-orm'
import { customers } from './db/schema'
import type { Db } from './db/types'

export async function upsertCustomer(db: Db, input: { id: string; tenantId: string; name: string }) {
  const [row] = await db
    .insert(customers)
    .values(input)
    .onConflictDoUpdate({
      target: customers.id,
      set: { name: input.name },
      setWhere: eq(customers.tenantId, input.tenantId),
    })
    .returning({ id: customers.id, name: customers.name })
  return row
}
```

## 7. A batch insert

Rules: `DRZ-QUERY-07`. The empty list returns before `values()`.
`src/invoices.batch.ts`:

```ts
import { invoices } from './db/schema'
import type { Db } from './db/types'

export async function addInvoices(
  db: Db,
  input: { tenantId: string; customerId: string; amountsCents: number[] },
) {
  if (input.amountsCents.length === 0) return []
  return db
    .insert(invoices)
    .values(
      input.amountsCents.map((amountCents) => ({
        tenantId: input.tenantId,
        customerId: input.customerId,
        amountCents,
      })),
    )
    .returning({ id: invoices.id })
}
```

## 8. Tests on PGlite

Step 4 of the skill: `testDb()` of the drizzle-schema examples, built by
`migrate()`. Each rule above has a test that fails if the rule is broken.
`test/invoices.query.test.ts`:

```ts
import { expect, test } from 'bun:test'
import { eq } from 'drizzle-orm'
import { customers, invoices } from '../src/db/schema'
import { getCustomerWithInvoices } from '../src/customer.read'
import { searchCustomers } from '../src/customer.search'
import { upsertCustomer } from '../src/customer.upsert'
import { deleteDraftInvoice, markInvoicePaid } from '../src/invoice.guarded'
import { setInvoiceNote } from '../src/invoice.note'
import { addInvoices } from '../src/invoices.batch'
import { listInvoices } from '../src/invoices.list'
import { testDb } from './db'

async function seed() {
  const db = await testDb()
  const tenantId = crypto.randomUUID()
  const [customer] = await db.insert(customers).values({ name: 'Ana', tenantId }).returning()
  const rows = await db
    .insert(invoices)
    .values([
      { customerId: customer!.id, tenantId, amountCents: 100, status: 'draft', note: 'first' },
      { customerId: customer!.id, tenantId, amountCents: 200, status: 'issued' },
      { customerId: customer!.id, tenantId: crypto.randomUUID(), amountCents: 300 },
    ])
    .returning()
  return { db, tenantId, customer: customer!, draft: rows[0]!, issued: rows[1]! }
}

test('lists with every filter optional and undefined ones skipped', async () => {
  const { db, tenantId, customer } = await seed()
  expect(await listInvoices(db, { tenantId })).toHaveLength(2)
  expect(await listInvoices(db, { tenantId, status: 'issued' })).toHaveLength(1)
  expect(await listInvoices(db, { tenantId, customerId: customer.id, status: 'paid' })).toHaveLength(0)
})

test('reads a customer with its invoices in one query', async () => {
  const { db, tenantId, customer } = await seed()
  const found = await getCustomerWithInvoices(db, { tenantId, customerId: customer.id })
  expect(found?.invoices).toHaveLength(3)
  expect(await getCustomerWithInvoices(db, { tenantId: crypto.randomUUID(), customerId: customer.id })).toBeUndefined()
})

test('binds the search term, so a quote or a wildcard is data', async () => {
  const { db, tenantId } = await seed()
  expect(await searchCustomers(db, { tenantId, term: 'an' })).toHaveLength(1)
  expect(await searchCustomers(db, { tenantId, term: "x'; DROP TABLE customers; --" })).toHaveLength(0)
  expect(await db.select().from(customers)).toHaveLength(1)
})

test('clears a field with an explicit null', async () => {
  const { db, tenantId, draft } = await seed()
  expect(await setInvoiceNote(db, { tenantId, invoiceId: draft.id, note: null })).toBe(true)
  const [row] = await db.select({ note: invoices.note }).from(invoices).where(eq(invoices.id, draft.id))
  expect(row!.note).toBeNull()
})

test('a guarded update and delete report zero rows instead of succeeding', async () => {
  const { db, tenantId, draft, issued } = await seed()
  expect(await markInvoicePaid(db, { tenantId, invoiceId: draft.id })).toBeUndefined()
  expect(await markInvoicePaid(db, { tenantId, invoiceId: issued.id })).toMatchObject({ status: 'paid' })
  expect(await markInvoicePaid(db, { tenantId, invoiceId: issued.id })).toBeUndefined()
  expect(await deleteDraftInvoice(db, { tenantId, invoiceId: issued.id })).toBe(false)
  expect(await deleteDraftInvoice(db, { tenantId: crypto.randomUUID(), invoiceId: draft.id })).toBe(false)
  expect(await deleteDraftInvoice(db, { tenantId, invoiceId: draft.id })).toBe(true)
})

test('upserts by key and never overwrites another tenant row', async () => {
  const { db, tenantId, customer } = await seed()
  expect(await upsertCustomer(db, { id: customer.id, tenantId, name: 'Ana Maria' })).toMatchObject({ name: 'Ana Maria' })
  expect(await upsertCustomer(db, { id: customer.id, tenantId: crypto.randomUUID(), name: 'Hijack' })).toBeUndefined()
  const [row] = await db.select({ name: customers.name }).from(customers).where(eq(customers.id, customer.id))
  expect(row!.name).toBe('Ana Maria')
})

test('a batch insert accepts the empty list', async () => {
  const { db, tenantId, customer } = await seed()
  expect(await addInvoices(db, { tenantId, customerId: customer.id, amountsCents: [] })).toEqual([])
  expect(await addInvoices(db, { tenantId, customerId: customer.id, amountsCents: [10, 20] })).toHaveLength(2)
})
```
