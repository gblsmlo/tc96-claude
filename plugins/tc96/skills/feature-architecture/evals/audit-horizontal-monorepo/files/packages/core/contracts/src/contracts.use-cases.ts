import { eq } from 'drizzle-orm'
import type { ContractView } from './contracts.contract'

export function createContractsUseCases(db: any, table: any) {
  return {
    async getContract(id: string): Promise<ContractView | null> {
      const [row] = await db.select().from(table).where(eq(table.id, id))
      return row ?? null
    },
  }
}
