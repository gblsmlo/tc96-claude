import { type OrderRow, store } from './store'

export type Order = { id: number; customer: string; amount: number; note: string }

const toOrder = (row: OrderRow): Order => ({
  id: row.id,
  customer: row.customer,
  amount: row.amount as unknown as number,
  note: row.note ?? '',
})

export const listOrders = async (): Promise<Order[]> => (await store.list()).map(toOrder)

export const saveNote = async (id: number, note: string): Promise<void> => {
  if (note.length > 40) throw new Error('note is longer than 40 characters')
  await store.setNote(id, note.trim())
}
