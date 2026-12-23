export type OrderRow = { id: number; customer: string; amount: string; note: string | null }

const rows: OrderRow[] = [
  { id: 1, customer: 'Ana', amount: '10.00', note: null },
  { id: 2, customer: 'Bruno', amount: '20.00', note: 'gift' },
  { id: 3, customer: 'Carla', amount: '5.50', note: null },
]

export const store = {
  list: async (): Promise<OrderRow[]> => rows.map((row) => ({ ...row })),
  setNote: async (id: number, note: string): Promise<void> => {
    const row = rows.find((candidate) => candidate.id === id)
    if (!row) throw new Error(`order ${id} not found`)
    row.note = note
  },
}
