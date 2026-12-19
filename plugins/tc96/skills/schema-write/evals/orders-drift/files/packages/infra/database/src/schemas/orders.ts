import { integer, pgEnum, pgTable, serial, text, timestamp, uuid, varchar } from 'drizzle-orm/pg-core'

export const orderStatus = pgEnum('order_status', ['open', 'shipped', 'cancelled'])

export const orders = pgTable('orders', {
  id: serial('id').primaryKey(),
  customerId: uuid('customer_id').notNull(),
  reference: varchar('reference', { length: 40 }).notNull(),
  note: varchar('note', { length: 280 }),
  status: orderStatus('status').notNull().default('open'),
  internalMemo: text('internal_memo'),
  placedAt: timestamp('placed_at', { withTimezone: true }).notNull().defaultNow(),
})
