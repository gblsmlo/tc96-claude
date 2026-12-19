import { Elysia } from 'elysia'
import { ordersRoutes } from './features/orders/orders.routes'

export const app = new Elysia().use(ordersRoutes)

export type App = typeof app
