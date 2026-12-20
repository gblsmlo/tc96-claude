---
description: The canonical drizzle-zod 0.x code of the drizzle-zod skill, one example per schema built from a table (select, insert and update schemas, request body, PATCH, response, query string, a hand-written contract and its drift test) and its tests, each naming the DRZ-ZOD-* rules it applies.
---

# drizzle-zod examples

The shape of the code the skill writes, checked on drizzle-zod 0.8.3,
drizzle-orm 0.45.4 and zod 4.6.7 with `tsc --noEmit` and `bun test`. Names
(`invoices`, `tenantId`) are placeholders, on the table of the
[drizzle-schema examples](../../drizzle-schema/references/examples.md) § 2
plus two columns, `note: text()` (nullable) and
`meta: jsonb().$type<InvoiceMeta>()` (nullable), with
`type InvoiceMeta = { channel: 'web' | 'api'; tags: string[] }` exported from
the schema file. The structure is what write mode copies and review mode
compares against. On the 1.x line the import changes to `drizzle-orm/zod`
(Drizzle guide § 3); keep the structure. A project file that differs wins
(step 1 of the skill).

## Contents

1. Select, insert and update schemas from the table
2. Request body: narrowed with `.pick()`
3. PATCH body: refuses `{}`
4. Response: narrowed with `.omit()`
5. Query string: `createSchemaFactory({ coerce })`
6. A contract that cannot import the table
7. The drift test
8. Tests

## 1. Select, insert and update schemas from the table

Rules: `DRZ-ZOD-01`, `DRZ-ZOD-05`, `DRZ-ZOD-07`. `src/db/invoice.rows.ts`,
in persistence, where the table can be imported. A rule on a column goes
through the callback form: `note` and `meta` are nullable, and the callback
keeps `null` and `undefined` where a plain schema in their place drops them
without an error. The jsonb column gets a Zod schema for its `T`; `satisfies`
fails the type check when `Meta` and `InvoiceMeta` drift. The generated
objects strip unknown keys: they are not a boundary yet (§ 2).

```ts
import { createInsertSchema, createSelectSchema, createUpdateSchema } from 'drizzle-zod'
import { z } from 'zod'
import { invoices, type InvoiceMeta } from './schema'

export const Meta = z.strictObject({
  channel: z.enum(['web', 'api']),
  tags: z.array(z.string().min(1)),
}) satisfies z.ZodType<InvoiceMeta>

export const SelectInvoice = createSelectSchema(invoices)

export const InsertInvoice = createInsertSchema(invoices, {
  amountCents: (s) => s.positive(),
  note: (s) => s.trim().max(500),
  meta: () => Meta,
})

export const UpdateInvoice = createUpdateSchema(invoices, {
  amountCents: (s) => s.positive(),
  note: (s) => s.trim().max(500),
  meta: () => Meta,
})
```

## 2. Request body: narrowed with `.pick()`

Rules: `DRZ-ZOD-03`, `ZOD-SCHEMA-01`, `SCH-06`. `src/db/invoice.create.ts`.
`.pick()` names the fields the caller sets; `status` and `tenantId` stay out
(the service adds them after parsing). The picked object strips unknown keys,
so `z.strictObject(...shape)` makes a `status` sent by the caller an error.

```ts
import { z } from 'zod'
import { InsertInvoice } from './invoice.rows'

export const CreateInvoiceBody = z.strictObject(
  InsertInvoice.pick({ customerId: true, amountCents: true, note: true, meta: true }).shape,
)

export type CreateInvoiceBody = z.infer<typeof CreateInvoiceBody>
```

## 3. PATCH body: refuses `{}`

Rules: `DRZ-ZOD-06`, `ZOD-SCHEMA-01`. `src/db/invoice.patch.ts`. Every field
of `createUpdateSchema` is optional, so `{}` parses and would reach
`set({})`. The check counts defined values: `{ note: undefined }` is empty
too, `{ note: null }` clears the column (`DRZ-QUERY-05`).

```ts
import { z } from 'zod'
import { UpdateInvoice } from './invoice.rows'

export const PatchInvoiceBody = z
  .strictObject(UpdateInvoice.pick({ amountCents: true, note: true, meta: true }).shape)
  .refine((v) => Object.values(v).some((x) => x !== undefined), {
    error: 'send at least one field',
  })
```

## 4. Response: narrowed with `.omit()`

Rules: `DRZ-ZOD-03`, `SCH-07`. `src/db/invoice.response.ts`. The tenant is an
internal key; a secret or a hash column leaves the same way. A response
strips what it does not name, which is what an output allow-list wants.

```ts
import { SelectInvoice } from './invoice.rows'

export const InvoiceResponse = SelectInvoice.omit({ tenantId: true })
```

## 5. Query string: `createSchemaFactory({ coerce })`

Rules: `DRZ-ZOD-04`, `SCH-08`, `ZOD-SCHEMA-01`. `src/db/invoice.query.ts`.
The factory's schemas coerce the types named, so no `Number()` or
`new Date()` runs around the parse. Name the types (`number`, `date`) rather
than `coerce: true`. A coerced number turns blank text into `0`; `.positive()`
in the callback refuses it. Every filter is optional, and a key the route
does not list is refused.

```ts
import { createSchemaFactory } from 'drizzle-zod'
import { z } from 'zod'
import { invoices } from './schema'

const { createSelectSchema: createQuerySchema } = createSchemaFactory({
  coerce: { number: true, date: true },
})

export const ListInvoicesQuery = z.strictObject(
  createQuerySchema(invoices, { amountCents: (s) => s.positive() })
    .pick({ status: true, amountCents: true, createdAt: true })
    .partial().shape,
)
```

## 6. A contract that cannot import the table

Rules: `DRZ-ZOD-01` (the exception), `SCH-05`. `src/invoice.contract.ts`,
in the contract's package: hand-written with `zod` only, never an import of
the table or of `drizzle-zod`. It states the value, not the column: the date
travels as an ISO string. Its proof is § 7.

```ts
import { z } from 'zod'

export const InvoiceStatus = z.enum(['draft', 'issued', 'paid'])

export const InvoiceOut = z.strictObject({
  id: z.uuid(),
  customerId: z.uuid(),
  status: InvoiceStatus,
  amountCents: z.number().int(),
  note: z.string().nullable(),
  meta: z.strictObject({ channel: z.enum(['web', 'api']), tags: z.array(z.string()) }).nullable(),
  createdAt: z.iso.datetime(),
})

export const CreateInvoiceIn = z.strictObject({
  customerId: z.uuid(),
  amountCents: z.number().int().positive(),
  note: z.string().max(500).nullish(),
})
```

## 7. The drift test

Rules: `SCH-09`, `SCH-11`. `test/invoice.drift.test.ts`, in persistence,
which may import both. It fails when a contract field is missing from the
table or differs in nullability, when an enum has a value on one side only,
and when the contract accepts a value the column refuses. No database is
needed.

```ts
import { expect, test } from 'bun:test'
import { InsertInvoice, SelectInvoice } from '../src/db/invoice.rows'
import { invoiceStatus } from '../src/db/schema'
import { CreateInvoiceIn, InvoiceOut, InvoiceStatus } from '../src/invoice.contract'

test('each contract output field exists in the table, with the same nullability', () => {
  for (const [name, field] of Object.entries(InvoiceOut.shape)) {
    const column = SelectInvoice.shape[name as keyof typeof SelectInvoice.shape]
    expect(column, name).toBeDefined()
    expect(field.safeParse(null).success, `${name} nullability`).toBe(column.safeParse(null).success)
  }
})

test('the contract enum has the values of the column enum', () => {
  expect(InvoiceStatus.options).toEqual([...invoiceStatus.enumValues])
})

test('the contract output leaves out only the columns the caller must not see', () => {
  const unseen = Object.keys(SelectInvoice.shape).filter((k) => !(k in InvoiceOut.shape))
  expect(unseen.sort()).toEqual(['tenantId', 'updatedAt'])
})

test('the contract input never accepts a value the column refuses', () => {
  const samples: Record<string, unknown[]> = {
    customerId: ['0b6c6f2e-3f0e-4a59-9a43-6a2f1d1f4c11', 'not-a-uuid'],
    amountCents: [1, 0, -1, 1.5],
    note: [null, 'ok', 'x'.repeat(501)],
  }
  for (const [name, values] of Object.entries(samples)) {
    const column = InsertInvoice.shape[name as keyof typeof InsertInvoice.shape]
    const field = CreateInvoiceIn.shape[name as keyof typeof CreateInvoiceIn.shape]
    for (const value of values) {
      if (field.safeParse(value).success) {
        expect(column.safeParse(value).success, `${name}: ${String(value)}`).toBe(true)
      }
    }
  }
})
```

## 8. Tests

Rules: `SCH-11`, `ZOD-ERROR-04`. Each rule has an accepted case checked on the
parsed output and a refused case asserted on `code` and `path`, never on
`message`. The server-owned column and the absent tenant are the proofs of
`SCH-06` and `SCH-07`. `test/invoice.zod.test.ts`:

```ts
import { describe, expect, test } from 'bun:test'
import { CreateInvoiceBody } from '../src/db/invoice.create'
import { PatchInvoiceBody } from '../src/db/invoice.patch'
import { ListInvoicesQuery } from '../src/db/invoice.query'
import { InvoiceResponse } from '../src/db/invoice.response'

const valid = {
  customerId: '0b6c6f2e-3f0e-4a59-9a43-6a2f1d1f4c11',
  amountCents: 1250,
  meta: { channel: 'web', tags: ['a'] },
}

describe('CreateInvoiceBody', () => {
  test('accepts the fields the caller sets, and a null note', () => {
    const r = CreateInvoiceBody.safeParse({ ...valid, note: null })
    expect(r.success).toBe(true)
    expect(r.data?.note).toBeNull()
  })

  test('refuses a server-owned column', () => {
    const r = CreateInvoiceBody.safeParse({ ...valid, status: 'paid', tenantId: valid.customerId })
    expect(r.error?.issues).toMatchObject([{ code: 'unrecognized_keys', path: [] }])
  })

  test('refuses an amount of zero', () => {
    const r = CreateInvoiceBody.safeParse({ ...valid, amountCents: 0 })
    expect(r.error?.issues).toMatchObject([{ code: 'too_small', path: ['amountCents'] }])
  })

  test('refuses a jsonb value that is not an InvoiceMeta', () => {
    const r = CreateInvoiceBody.safeParse({ ...valid, meta: { channel: 'web', tags: [''] } })
    expect(r.error?.issues).toMatchObject([{ code: 'too_small', path: ['meta', 'tags', 0] }])
  })
})

describe('PatchInvoiceBody', () => {
  test('accepts one field, and a null that clears it', () => {
    expect(PatchInvoiceBody.safeParse({ note: null }).data).toEqual({ note: null })
  })

  test('refuses the empty object', () => {
    const r = PatchInvoiceBody.safeParse({})
    expect(r.error?.issues).toMatchObject([{ code: 'custom', path: [] }])
  })
})

describe('InvoiceResponse', () => {
  test('leaves the tenant out of what it returns', () => {
    const row = {
      id: valid.customerId,
      customerId: valid.customerId,
      status: 'draft',
      amountCents: 100,
      note: null,
      meta: null,
      tenantId: valid.customerId,
      createdAt: new Date(),
      updatedAt: new Date(),
    }
    const r = InvoiceResponse.safeParse(row)
    expect(r.success).toBe(true)
    expect(r.data).not.toHaveProperty('tenantId')
  })
})

describe('ListInvoicesQuery', () => {
  test('coerces the query string values it accepts', () => {
    const r = ListInvoicesQuery.safeParse({ amountCents: '12', createdAt: '2026-01-10', status: 'paid' })
    expect(r.data?.amountCents).toBe(12)
    expect(r.data?.createdAt).toEqual(new Date('2026-01-10'))
  })

  test('refuses a blank number', () => {
    const r = ListInvoicesQuery.safeParse({ amountCents: ' ' })
    expect(r.error?.issues).toMatchObject([{ code: 'too_small', path: ['amountCents'] }])
  })

  test('refuses an unknown key and a bad date', () => {
    expect(ListInvoicesQuery.safeParse({ tenantId: 'x' }).error?.issues).toMatchObject([
      { code: 'unrecognized_keys', path: [] },
    ])
    expect(ListInvoicesQuery.safeParse({ createdAt: 'nope' }).error?.issues).toMatchObject([
      { code: 'invalid_type', path: ['createdAt'] },
    ])
  })
})
```
