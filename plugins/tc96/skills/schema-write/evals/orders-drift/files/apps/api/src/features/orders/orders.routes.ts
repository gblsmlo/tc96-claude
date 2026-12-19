import { Elysia } from 'elysia'
import { z } from 'zod'

const orderBody = z.object({
  reference: z.string().min(1).max(64),
  note: z.string().max(280).optional(),
})

const order = z.object({
  id: z.number(),
  reference: z.string(),
  note: z.string().nullable(),
  status: z.enum(['open', 'shipped', 'cancelled']),
  internalMemo: z.string().nullable(),
  placedAt: z.string(),
})

const store: z.infer<typeof order>[] = []

export const ordersRoutes = new Elysia().post(
  '/orders',
  ({ body }) => {
    const created = {
      id: store.length + 1,
      reference: body.reference,
      note: body.note ?? null,
      status: 'open' as const,
      internalMemo: null,
      placedAt: new Date().toISOString(),
    }
    store.push(created)
    return created
  },
  { body: orderBody, response: { 200: order } },
)
