import { createDatabase } from '@acme/infra-database'
import type { ContractView } from '@acme/core-contracts/contract'

const db = createDatabase('postgres://localhost/acme')

export async function loadContract(id: string): Promise<ContractView> {
  return { id, status: 'active' }
}
export const debugDb = db
