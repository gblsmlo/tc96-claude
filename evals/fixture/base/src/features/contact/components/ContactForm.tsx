import { zodResolver } from '@hookform/resolvers/zod'
import { useForm } from 'react-hook-form'
import { z } from 'zod'

const contactSchema = z.object({
  name: z.string().min(1, 'Name is required'),
  message: z.string().min(10, 'Message must have at least 10 characters'),
})
type ContactValues = z.infer<typeof contactSchema>

export function ContactForm({ onSubmit }: { onSubmit: (values: ContactValues) => Promise<void> }) {
  const { register, handleSubmit, formState } = useForm<ContactValues>({ resolver: zodResolver(contactSchema) })
  return (
    <form onSubmit={handleSubmit(onSubmit)} className="flex flex-col gap-2">
      <label htmlFor="name">Name</label>
      <input id="name" {...register('name')} />
      {formState.errors.name && <p role="alert">{formState.errors.name.message}</p>}
      <label htmlFor="message">Message</label>
      <textarea id="message" {...register('message')} />
      {formState.errors.message && <p role="alert">{formState.errors.message.message}</p>}
      <button type="submit" disabled={formState.isSubmitting}>Send</button>
    </form>
  )
}
