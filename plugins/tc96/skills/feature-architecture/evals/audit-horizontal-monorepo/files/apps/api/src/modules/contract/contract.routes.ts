import { Elysia } from 'elysia'

export const contractRoutes = (contracts: { getContract(id: string): Promise<unknown> }) =>
  new Elysia({ prefix: '/contracts' }).get('/:id', ({ params }) => contracts.getContract(params.id))
