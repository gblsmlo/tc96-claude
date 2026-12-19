import type { OrderForm } from './order-form-schema'

export type Order = {
  id: number
  reference: string
  note: string | null
  status: 'open' | 'shipped' | 'cancelled'
  placedAt: string
}

export async function createOrder(input: OrderForm): Promise<Order> {
  const res = await fetch('/api/orders', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(input),
  })
  if (!res.ok) throw new Error(`createOrder: ${res.status}`)
  return res.json()
}
