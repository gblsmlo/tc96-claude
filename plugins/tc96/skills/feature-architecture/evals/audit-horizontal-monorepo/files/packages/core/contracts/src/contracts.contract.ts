import { z } from 'zod'

export const contractView = z.object({ id: z.uuid(), status: z.enum(['active', 'cancelled']) })
export type ContractView = z.infer<typeof contractView>
