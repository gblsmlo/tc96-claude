import { z } from 'zod'

export const orderFormSchema = z.object({
  reference: z.string().min(1).max(40),
  note: z.string().max(500).nullable(),
})

export type OrderForm = z.infer<typeof orderFormSchema>
