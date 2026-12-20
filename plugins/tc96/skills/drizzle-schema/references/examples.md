---
description: The canonical Drizzle ORM 0.x PostgreSQL code of the drizzle-schema skill (shared columns, tables, enum, foreign keys, indexes, relations, client, config, the database type, a PGlite test, an enum value removed), each naming the DRZ-* rules it applies.
---

# Drizzle examples

The shape of the code the skill writes, checked on drizzle-orm 0.45.4,
drizzle-kit 0.31.11 and PGlite 0.6.3 with `tsc --noEmit`, `drizzle-kit generate`
and `bun test`. Names (`invoices`, `tenantId`) are placeholders; the
structure is what the skill copies. On the 1.x line the relations, the
migration folder and the Zod package change (Drizzle guide § 3): keep the
structure, write the 1.x API. A project file that differs wins (step 1 of the
skill).

## Contents

1. Shared columns
2. Tables, enum, foreign keys, indexes, relations
3. Config and client
4. The database type and a data-access signature
5. A test on PGlite
6. Removing an enum value
7. Scripts

## 1. Shared columns

Rules: `DRZ-SCHEMA-03`. `src/db/columns.ts`:

```ts
import { timestamp, uuid } from 'drizzle-orm/pg-core'

export const timestamps = {
  createdAt: timestamp({ withTimezone: true }).notNull().defaultNow(),
  updatedAt: timestamp({ withTimezone: true })
    .notNull()
    .defaultNow()
    .$onUpdate(() => new Date()),
}

export const tenantColumns = {
  tenantId: uuid().notNull(),
}
```

## 2. Tables, enum, foreign keys, indexes, relations

Rules: `DRZ-CORE-02`, `DRZ-SCHEMA-03`, `DRZ-SCHEMA-08`, `DRZ-REL-06`.
`src/db/schema.ts`, the file `drizzle-kit` reads: every table and enum is
exported; the column names are camelCase in TypeScript and the `casing` of
§ 3 writes them snake_case; each relation has a `.references()` behind it,
and each foreign key that queries filter or join on has an index.

```ts
import { relations } from 'drizzle-orm'
import { index, integer, pgEnum, pgTable, text, uuid } from 'drizzle-orm/pg-core'
import { tenantColumns, timestamps } from './columns'

export const invoiceStatus = pgEnum('invoice_status', ['draft', 'issued', 'paid'])

export const customers = pgTable('customers', {
  id: uuid().primaryKey().defaultRandom(),
  name: text().notNull(),
  ...tenantColumns,
  ...timestamps,
})

export const invoices = pgTable(
  'invoices',
  {
    id: uuid().primaryKey().defaultRandom(),
    customerId: uuid()
      .notNull()
      .references(() => customers.id, { onDelete: 'restrict' }),
    status: invoiceStatus().notNull().default('draft'),
    amountCents: integer().notNull(),
    ...tenantColumns,
    ...timestamps,
  },
  (t) => [index().on(t.customerId), index().on(t.tenantId, t.status)],
)

export const customersRelations = relations(customers, ({ many }) => ({
  invoices: many(invoices),
}))

export const invoicesRelations = relations(invoices, ({ one }) => ({
  customer: one(customers, { fields: [invoices.customerId], references: [customers.id] }),
}))
```

## 3. Config and client

Rules: `DRZ-SCHEMA-07` (the same `casing` in both files), `DRZ-CORE-04`
(one client, at module scope). `drizzle.config.ts`:

```ts
import { defineConfig } from 'drizzle-kit'

export default defineConfig({
  dialect: 'postgresql',
  schema: './src/db/schema.ts',
  out: './drizzle',
  casing: 'snake_case',
  dbCredentials: { url: process.env.DATABASE_URL! },
})
```

`src/db/client.ts`, with the tables and relations passed to the client:

```ts
import { drizzle } from 'drizzle-orm/node-postgres'
import * as schema from './schema'
import type { Db } from './types'

export const db: Db = drizzle(process.env.DATABASE_URL!, { schema, casing: 'snake_case' })
```

## 4. The database type and a data-access signature

Rules: `DRZ-CORE-03`. `src/db/types.ts` names the database by its dialect,
not its driver, so the same function takes the app client, a PGlite client in
tests and `tx` inside a transaction:

```ts
import type { PgDatabase, PgQueryResultHKT } from 'drizzle-orm/pg-core'
import type * as schema from './schema'

export type Db = PgDatabase<PgQueryResultHKT, typeof schema>
```

A data-access function: the database first, the rest in one typed input
object; an enum value's type comes from the enum.

```ts
import { and, eq } from 'drizzle-orm'
import { invoiceStatus, invoices } from './db/schema'
import type { Db } from './db/types'

export async function listCustomerInvoices(
  db: Db,
  input: { tenantId: string; customerId: string; status?: (typeof invoiceStatus.enumValues)[number] },
) {
  return db
    .select({ id: invoices.id, status: invoices.status, amountCents: invoices.amountCents })
    .from(invoices)
    .where(
      and(
        eq(invoices.tenantId, input.tenantId),
        eq(invoices.customerId, input.customerId),
        input.status ? eq(invoices.status, input.status) : undefined,
      ),
    )
}
```

## 5. A test on PGlite

Step 5 of the skill: the test database is built by `migrate()` from the
migration files, never by `push`, so the test also proves the migrations.
`test/db.ts`:

```ts
import { PGlite } from '@electric-sql/pglite'
import { drizzle } from 'drizzle-orm/pglite'
import { migrate } from 'drizzle-orm/pglite/migrator'
import * as schema from '../src/db/schema'
import type { Db } from '../src/db/types'

export async function testDb(): Promise<Db> {
  const db = drizzle(new PGlite(), { schema, casing: 'snake_case' })
  await migrate(db, { migrationsFolder: './drizzle' })
  return db
}
```

```ts
import { expect, test } from 'bun:test'
import { customers, invoices } from '../src/db/schema'
import { listCustomerInvoices } from '../src/invoices.data'
import { testDb } from './db'

test('lists only the tenant invoices of the customer, inside a transaction too', async () => {
  const db = await testDb()
  const tenantId = crypto.randomUUID()
  const [customer] = await db.insert(customers).values({ name: 'Ana', tenantId }).returning()
  await db.insert(invoices).values([
    { customerId: customer!.id, tenantId, amountCents: 100 },
    { customerId: customer!.id, tenantId: crypto.randomUUID(), amountCents: 200 },
  ])
  const rows = await db.transaction((tx) => listCustomerInvoices(tx, { tenantId, customerId: customer!.id }))
  expect(rows).toHaveLength(1)
  expect(rows[0]!.amountCents).toBe(100)
})
```

## 6. Removing an enum value

Rules: `DRZ-MIG-05`, `DRZ-MIG-07`, and the person's yes (a removed enum
value loses data). With `'draft'` removed from `invoiceStatus` and the column
default moved to `'issued'`, `generate` writes the six statements below
without the `UPDATE`; a `draft` row then fails the final cast. The `UPDATE`
is added by hand, after the column becomes `text` and before the type is
recreated, while no database has applied the file (`DRZ-MIG-06`):

```sql
ALTER TABLE "invoices" ALTER COLUMN "status" SET DATA TYPE text;--> statement-breakpoint
UPDATE "invoices" SET "status" = 'issued' WHERE "status" = 'draft';--> statement-breakpoint
ALTER TABLE "invoices" ALTER COLUMN "status" SET DEFAULT 'issued'::text;--> statement-breakpoint
DROP TYPE "public"."invoice_status";--> statement-breakpoint
CREATE TYPE "public"."invoice_status" AS ENUM('issued', 'paid');--> statement-breakpoint
ALTER TABLE "invoices" ALTER COLUMN "status" SET DEFAULT 'issued'::"public"."invoice_status";--> statement-breakpoint
ALTER TABLE "invoices" ALTER COLUMN "status" SET DATA TYPE "public"."invoice_status" USING "status"::"public"."invoice_status";
```

Which value the old rows take is the person's answer, not the agent's.

## 7. Scripts

`package.json`, added after the install yes:

```json
{
  "scripts": {
    "db:generate": "drizzle-kit generate",
    "db:migrate": "drizzle-kit migrate"
  }
}
```
