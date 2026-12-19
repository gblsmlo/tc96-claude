import { Elysia } from 'elysia'
import { createContractsUseCases } from '@acme/core-contracts'
import { createDatabase } from '@acme/infra-database'
import { contractRoutes } from './modules/contract'

const db = createDatabase(process.env.DATABASE_URL ?? '')
export const app = new Elysia().use(contractRoutes(createContractsUseCases(db, {})))
export type App = typeof app
