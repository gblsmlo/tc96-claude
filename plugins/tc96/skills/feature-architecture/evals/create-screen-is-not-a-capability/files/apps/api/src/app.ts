import { contractsRoutes } from './features/contracts'
import { billingRoutes } from './features/billing'

export const app = [contractsRoutes, billingRoutes]
export type App = typeof app
