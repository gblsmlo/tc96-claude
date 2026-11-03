import { zodResolver } from '@hookform/resolvers/zod'
import { useId } from 'react'
import { useForm } from 'react-hook-form'
import { z } from 'zod'

export const contactSchema = z.object({
  name: z.string().min(1, 'Name is required'),
  email: z.string().trim().min(1, 'Email is required').pipe(z.email('Enter a valid email')),
  message: z.string().min(10, 'Message must have at least 10 characters'),
})
type ContactValues = z.infer<typeof contactSchema>

export function ContactForm({ onSubmit }: { onSubmit: (values: ContactValues) => Promise<void> }) {
  const { register, handleSubmit, formState } = useForm<ContactValues>({ resolver: zodResolver(contactSchema) })
  const id = useId()
  const emailErrorId = `${id}-email-error`
  return (
    // noValidate: Zod owns validation; native type="email" checks would block submit before our messages render.
    <form onSubmit={handleSubmit(onSubmit)} noValidate className="flex flex-col gap-2">
      <label htmlFor={`${id}-name`}>Name</label>
      <input id={`${id}-name`} {...register('name')} />
      {formState.errors.name && <p role="alert">{formState.errors.name.message}</p>}
      <label htmlFor={`${id}-email`}>Email</label>
      <input
        id={`${id}-email`}
        type="email"
        autoComplete="email"
        aria-invalid={formState.errors.email ? true : undefined}
        aria-describedby={formState.errors.email ? emailErrorId : undefined}
        {...register('email')}
      />
      {formState.errors.email && (
        <p id={emailErrorId} role="alert">
          {formState.errors.email.message}
        </p>
      )}
      <label htmlFor={`${id}-message`}>Message</label>
      <textarea id={`${id}-message`} {...register('message')} />
      {formState.errors.message && <p role="alert">{formState.errors.message.message}</p>}
      <button type="submit" disabled={formState.isSubmitting}>
        Send
      </button>
    </form>
  )
}
