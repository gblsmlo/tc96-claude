---
description: The canonical code of the react-form skill: a native form with useActionState, React Hook Form over a Server Action and over a TanStack Query mutation, a useOptimistic list, and their tests, each section naming the REACT-FORM, REACT-FRM and RHF-BRIDGE rules it applies.
---

# React form examples

Checked with `tsc --noEmit` and `bun test` on react 19.3.1,
react-hook-form 7.94.0, @hookform/resolvers 7.0.24, zod 4.6.7,
@tanstack/react-query 5.108.9, typescript 5.9.3 and bun 1.5.0-canary.1. A
project file that differs wins.

## Contents

1. The schema and the HTTP helper
2. The action
3. A native form
4. An optimistic list
5. React Hook Form over a Server Action
6. React Hook Form over a TanStack Query mutation
7. Tests

## 1. The schema and the HTTP helper

Rules: `SCH-04`, `REACT-RSC-06`.

`src/topics/topic.ts`:

```ts
import { z } from 'zod'

export const newTopicSchema = z.object({
  title: z.string().trim().min(5, 'Use at least 5 characters.'),
  summary: z.string().trim().max(280, 'Use at most 280 characters.').default(''),
})
export type NewTopicInput = z.input<typeof newTopicSchema>
export type NewTopic = z.infer<typeof newTopicSchema>

export const topicSchema = newTopicSchema.extend({ id: z.uuid() })
export type Topic = z.infer<typeof topicSchema>

export type TopicValues = { title: string; summary: string }
export type TopicFieldErrors = Partial<Record<keyof TopicValues, string>>

export const emptyTopic: TopicValues = { title: '', summary: '' }

export function topicFieldErrors(error: z.ZodError<NewTopicInput>): TopicFieldErrors {
  const { fieldErrors } = z.flattenError(error)
  return { title: fieldErrors.title?.[0], summary: fieldErrors.summary?.[0] }
}
```

`src/lib/http.ts`:

```ts
export class HttpError extends Error {
  constructor(
    readonly status: number,
    readonly url: string,
  ) {
    super(`${url} answered ${status}`)
  }
}

export async function request(url: string, init: RequestInit = {}): Promise<unknown> {
  const response = await fetch(url, {
    ...init,
    headers: { 'content-type': 'application/json', ...init.headers },
  }).catch(() => {
    throw new HttpError(0, url)
  })
  if (!response.ok) throw new HttpError(response.status, url)
  return response.status === 204 ? null : response.json()
}
```

`src/profile/profile.ts`:

```ts
import { z } from 'zod'

export const profileSchema = z.object({
  name: z.string().trim().min(1, 'Enter your name.'),
  email: z.email('Enter a valid email.'),
})
export type Profile = z.infer<typeof profileSchema>
```

## 2. The action

Rules: `REACT-FORM-02`, `REACT-FORM-03`, `REACT-RSC-06`.

`src/topics/create-topic.ts`:

```ts
import { HttpError, request } from '../lib/http'
import {
  emptyTopic,
  type NewTopic,
  newTopicSchema,
  type Topic,
  type TopicFieldErrors,
  type TopicValues,
  topicFieldErrors,
  topicSchema,
} from './topic'

export type CreateTopicState = {
  status: 'idle' | 'created' | 'failed'
  values: TopicValues
  fieldErrors: TopicFieldErrors
  message?: string
}

export const initialCreateTopicState: CreateTopicState = {
  status: 'idle',
  values: emptyTopic,
  fieldErrors: {},
}

function text(formData: FormData, name: keyof TopicValues): string {
  const value = formData.get(name)
  return typeof value === 'string' ? value : ''
}

function readValues(payload: FormData | TopicValues): TopicValues {
  if (!(payload instanceof FormData)) return payload
  return { title: text(payload, 'title'), summary: text(payload, 'summary') }
}

async function postTopic(topic: NewTopic): Promise<Topic> {
  return topicSchema.parse(
    await request('/api/topics', { method: 'POST', body: JSON.stringify(topic) }),
  )
}

export async function createTopic(
  _previous: CreateTopicState,
  payload: FormData | TopicValues,
): Promise<CreateTopicState> {
  const values = readValues(payload)
  const parsed = newTopicSchema.safeParse(values)
  if (!parsed.success) {
    return { status: 'failed', values, fieldErrors: topicFieldErrors(parsed.error) }
  }

  try {
    await postTopic(parsed.data)
    return { status: 'created', values: emptyTopic, fieldErrors: {} }
  } catch (error) {
    if (!(error instanceof HttpError)) throw error
    if (error.status === 409) {
      return { status: 'failed', values, fieldErrors: { title: 'A topic with this title exists.' } }
    }
    return { status: 'failed', values, fieldErrors: {}, message: 'Could not save. Try again.' }
  }
}
```

## 3. A native form

Rules: `REACT-FORM-02`, `REACT-FORM-05`, `REACT-FRM-03`, `REACT-FRM-04`.

`src/lib/submit-button.tsx`:

```tsx
import type { ReactNode } from 'react'
import { useFormStatus } from 'react-dom'

export function SubmitButton({ children, pendingLabel }: { children: ReactNode; pendingLabel: string }) {
  const { pending } = useFormStatus()
  return (
    <button type="submit" disabled={pending}>
      {pending ? pendingLabel : children}
    </button>
  )
}
```

`src/topics/new-topic-form.tsx`:

```tsx
import { startTransition, useActionState, useId, useState } from 'react'
import { SubmitButton } from '../lib/submit-button'
import { type CreateTopicState, createTopic, initialCreateTopicState } from './create-topic'

export function NewTopicForm() {
  const id = useId()
  const [title, setTitle] = useState('')
  const [state, formAction, isPending] = useActionState(
    async (previous: CreateTopicState, formData: FormData) => {
      const next = await createTopic(previous, formData)
      if (next.status === 'created') startTransition(() => setTitle(''))
      return next
    },
    initialCreateTopicState,
  )
  const { fieldErrors } = state

  return (
    <form action={formAction}>
      <fieldset disabled={isPending}>
        <label htmlFor={`${id}-title`}>Title</label>
        <input
          id={`${id}-title`}
          name="title"
          value={title}
          onChange={(event) => setTitle(event.target.value)}
          aria-invalid={fieldErrors.title ? true : undefined}
          aria-describedby={fieldErrors.title ? `${id}-title-error` : `${id}-title-count`}
        />
        <p id={`${id}-title-count`}>{title.length} characters</p>
        {fieldErrors.title && (
          <p id={`${id}-title-error`} role="alert">
            {fieldErrors.title}
          </p>
        )}

        <label htmlFor={`${id}-summary`}>Summary</label>
        <textarea
          id={`${id}-summary`}
          name="summary"
          defaultValue={state.values.summary}
          aria-invalid={fieldErrors.summary ? true : undefined}
          aria-describedby={fieldErrors.summary ? `${id}-summary-error` : undefined}
        />
        {fieldErrors.summary && (
          <p id={`${id}-summary-error`} role="alert">
            {fieldErrors.summary}
          </p>
        )}

        {state.message && <p role="alert">{state.message}</p>}
        {state.status === 'created' && <p role="status">Topic created.</p>}
        <SubmitButton pendingLabel="Saving…">Save</SubmitButton>
      </fieldset>
    </form>
  )
}
```

## 4. An optimistic list

Rules: `REACT-FORM-03`, `REACT-FORM-07`.

`src/topics/topic-comments.tsx`:

```tsx
import { startTransition, useOptimistic, useState } from 'react'

export type Comment = { id: string; text: string }
type ShownComment = Comment & { sending?: true }

export function TopicComments({
  initial,
  send,
}: {
  initial: Comment[]
  send: (text: string) => Promise<Comment>
}) {
  const [comments, setComments] = useState(initial)
  const [error, setError] = useState<string | null>(null)
  const [shown, addShown] = useOptimistic<ShownComment[], string>(
    comments,
    (current, text) => [
      ...current,
      { id: `sending-${current.length}`, text, sending: true },
    ],
  )

  async function addComment(formData: FormData) {
    const text = String(formData.get('text') ?? '')
    setError(null)
    addShown(text)
    try {
      const saved = await send(text)
      startTransition(() => setComments((current) => [...current, saved]))
    } catch {
      startTransition(() => setError('Could not send the comment.'))
    }
  }

  return (
    <>
      <ul>
        {shown.map((comment) => (
          <li key={comment.id}>
            {comment.text}
            {comment.sending && ' (sending…)'}
          </li>
        ))}
      </ul>
      {error && <p role="alert">{error}</p>}
      <form action={addComment}>
        <input name="text" aria-label="Comment" />
        <button type="submit">Send</button>
      </form>
    </>
  )
}
```

## 5. React Hook Form over a Server Action

Rules: `RHF-BRIDGE-01`, `RHF-BRIDGE-02`, `REACT-FORM-04`, `REACT-FRM-03`.

`src/topics/new-topic-form-rhf.tsx`:

```tsx
import { zodResolver } from '@hookform/resolvers/zod'
import { startTransition, useActionState, useId } from 'react'
import { useForm } from 'react-hook-form'
import { type CreateTopicState, createTopic, initialCreateTopicState } from './create-topic'
import { emptyTopic, newTopicSchema, type TopicValues } from './topic'

export function NewTopicFormRhf() {
  const id = useId()
  const { register, handleSubmit, reset, formState: { errors } } = useForm({
    resolver: zodResolver(newTopicSchema),
    defaultValues: emptyTopic,
  })
  const [state, dispatch, isPending] = useActionState(
    async (previous: CreateTopicState, values: TopicValues) => {
      const next = await createTopic(previous, values)
      if (next.status === 'created') startTransition(() => reset(emptyTopic))
      return next
    },
    initialCreateTopicState,
  )
  const titleError = errors.title?.message ?? state.fieldErrors.title

  return (
    <form onSubmit={handleSubmit((values) => startTransition(() => dispatch(values)))} noValidate>
      <fieldset disabled={isPending}>
        <label htmlFor={`${id}-title`}>Title</label>
        <input
          id={`${id}-title`}
          {...register('title')}
          aria-invalid={titleError ? true : undefined}
          aria-describedby={titleError ? `${id}-title-error` : undefined}
        />
        {titleError && (
          <p id={`${id}-title-error`} role="alert">
            {titleError}
          </p>
        )}

        <label htmlFor={`${id}-summary`}>Summary</label>
        <textarea id={`${id}-summary`} {...register('summary')} />

        {state.message && <p role="alert">{state.message}</p>}
        {state.status === 'created' && <p role="status">Topic created.</p>}
        <button type="submit">{isPending ? 'Saving…' : 'Save'}</button>
      </fieldset>
    </form>
  )
}
```

## 6. React Hook Form over a TanStack Query mutation

Rules: `RHF-BRIDGE-01`, `RHF-BRIDGE-03`, `RHF-BRIDGE-05`, `REACT-FRM-03`,
`TSQ-MUT-02`, `TSQ-MUT-04`.

`src/profile/profile.queries.ts`:

```ts
import { queryOptions, useMutation, useQueryClient } from '@tanstack/react-query'
import { request } from '../lib/http'
import { type Profile, profileSchema } from './profile'

export const profileQueryOptions = queryOptions({
  queryKey: ['profile'],
  queryFn: async ({ signal }) => profileSchema.parse(await request('/api/profile', { signal })),
  staleTime: 60_000,
})

export function useSaveProfile() {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: async (profile: Profile) =>
      profileSchema.parse(
        await request('/api/profile', { method: 'PUT', body: JSON.stringify(profile) }),
      ),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: profileQueryOptions.queryKey }),
  })
}
```

`src/profile/profile-form.tsx`:

```tsx
import { zodResolver } from '@hookform/resolvers/zod'
import { useQuery } from '@tanstack/react-query'
import { useId } from 'react'
import { useForm } from 'react-hook-form'
import { HttpError } from '../lib/http'
import { profileSchema } from './profile'
import { profileQueryOptions, useSaveProfile } from './profile.queries'

export function ProfileForm() {
  const id = useId()
  const { data } = useQuery(profileQueryOptions)
  const save = useSaveProfile()
  const { register, handleSubmit, reset, setError, formState: { errors, isDirty } } = useForm({
    resolver: zodResolver(profileSchema),
    defaultValues: { name: '', email: '' },
    values: data,
    resetOptions: { keepDirtyValues: true },
  })

  const onSubmit = handleSubmit(async (profile) => {
    try {
      reset(await save.mutateAsync(profile))
    } catch (error) {
      if (error instanceof HttpError && error.status === 409) {
        setError('email', { type: 'server', message: 'This email is already in use.' })
      } else {
        setError('root.serverError', { type: 'server', message: 'Could not save. Try again.' })
      }
    }
  })

  return (
    <form onSubmit={onSubmit} noValidate>
      <fieldset disabled={save.isPending || !data}>
        <label htmlFor={`${id}-name`}>Name</label>
        <input
          id={`${id}-name`}
          {...register('name')}
          aria-invalid={errors.name ? true : undefined}
          aria-describedby={errors.name ? `${id}-name-error` : undefined}
        />
        {errors.name && (
          <p id={`${id}-name-error`} role="alert">
            {errors.name.message}
          </p>
        )}

        <label htmlFor={`${id}-email`}>Email</label>
        <input
          id={`${id}-email`}
          type="email"
          {...register('email')}
          aria-invalid={errors.email ? true : undefined}
          aria-describedby={errors.email ? `${id}-email-error` : undefined}
        />
        {errors.email && (
          <p id={`${id}-email-error`} role="alert">
            {errors.email.message}
          </p>
        )}

        {errors.root?.serverError && <p role="alert">{errors.root.serverError.message}</p>}
        <button type="submit" disabled={!isDirty}>
          {save.isPending ? 'Saving…' : 'Save'}
        </button>
      </fieldset>
    </form>
  )
}
```

## 7. Tests

`bunfig.toml`:

```toml
[test]
preload = ["./test-setup.ts"]
```

`test-setup.ts`:

```ts
import { GlobalRegistrator } from '@happy-dom/global-registrator'

GlobalRegistrator.register()
```

`src/test/fake-api.ts`:

```ts
type Handler = (url: string, init: RequestInit) => Response | Promise<Response>

export function stubFetch(handler: Handler): { calls: Array<{ url: string; init: RequestInit }>; restore: () => void } {
  const original = globalThis.fetch
  const calls: Array<{ url: string; init: RequestInit }> = []
  globalThis.fetch = (async (input: RequestInfo | URL, init: RequestInit = {}) => {
    calls.push({ url: String(input), init })
    return handler(String(input), init)
  }) as typeof fetch
  return { calls, restore: () => (globalThis.fetch = original) }
}

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } })
}

export function deferred<T>() {
  let resolve!: (value: T) => void
  let reject!: (reason: unknown) => void
  const promise = new Promise<T>((res, rej) => {
    resolve = res
    reject = rej
  })
  return { promise, resolve, reject }
}
```

`src/topics/new-topic-form.test.tsx`:

```tsx
import { afterEach, expect, test } from 'bun:test'
import { act, cleanup, fireEvent, render, screen } from '@testing-library/react'
import { deferred, json, stubFetch } from '../test/fake-api'
import { NewTopicForm } from './new-topic-form'

let restore = () => {}
afterEach(() => {
  cleanup()
  restore()
})

function fill(title: string, summary: string) {
  fireEvent.change(screen.getByLabelText('Title'), { target: { value: title } })
  fireEvent.change(screen.getByLabelText('Summary'), { target: { value: summary } })
}

test('a failed submit shows the field error and keeps what the user typed', async () => {
  restore = stubFetch(() => json({})).restore
  render(<NewTopicForm />)

  fill('abc', 'keep me')
  await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Save' })))

  expect(screen.getByRole('alert').textContent).toBe('Use at least 5 characters.')
  expect(screen.getByLabelText('Title')).toHaveProperty('value', 'abc')
  expect(screen.getByLabelText('Summary')).toHaveProperty('value', 'keep me')
})

test('while saving every control is disabled; success resets both kinds of field', async () => {
  const response = deferred<Response>()
  restore = stubFetch(() => response.promise).restore
  render(<NewTopicForm />)

  fill('Release notes', 'What shipped')
  await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Save' })))

  expect(screen.getByRole('button', { name: 'Saving…' })).toHaveProperty('disabled', true)
  expect(screen.getByRole('group')).toHaveProperty('disabled', true)

  await act(async () =>
    response.resolve(json({ id: '7f4c1a52-3c1e-4b8e-9d2a-1f0e5b6c7d8e', title: 'Release notes', summary: 'What shipped' }, 201)),
  )

  expect(screen.getByRole('status').textContent).toBe('Topic created.')
  expect(screen.getByLabelText('Title')).toHaveProperty('value', '')
  expect(screen.getByLabelText('Summary')).toHaveProperty('value', '')
  expect(screen.getByText('0 characters')).toBeDefined()
})
```

`src/profile/profile-form.test.tsx`:

```tsx
import { afterEach, expect, test } from 'bun:test'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { act, cleanup, fireEvent, render, screen } from '@testing-library/react'
import { deferred, json, stubFetch } from '../test/fake-api'
import type { Profile } from './profile'
import { ProfileForm } from './profile-form'
import { profileQueryOptions } from './profile.queries'

let restore = () => {}
afterEach(() => {
  cleanup()
  restore()
})

function renderForm() {
  const queryClient = new QueryClient({ defaultOptions: { queries: { retry: false } } })
  render(
    <QueryClientProvider client={queryClient}>
      <ProfileForm />
    </QueryClientProvider>,
  )
  return queryClient
}

function field(label: string) {
  return screen.getByLabelText(label) as HTMLInputElement
}

test('a refetch fills the fields the user did not touch and keeps the one they edited', async () => {
  let server: Profile = { name: 'Ada', email: 'ada@example.com' }
  restore = stubFetch(() => json(server)).restore
  const queryClient = renderForm()
  expect((await screen.findByDisplayValue('Ada')).id).toBe(field('Name').id)

  fireEvent.input(field('Name'), { target: { value: 'Ada Lovelace' } })
  server = { name: 'Ada L.', email: 'ada@lovelace.dev' }
  await act(() => queryClient.invalidateQueries({ queryKey: profileQueryOptions.queryKey }))

  expect((await screen.findByDisplayValue('ada@lovelace.dev')).id).toBe(field('Email').id)
  expect(field('Name').value).toBe('Ada Lovelace')
})

test('the form stays disabled until the invalidated profile is back', async () => {
  const refetch = deferred<Response>()
  let gets = 0
  restore = stubFetch((_url, init) => {
    if (init.method === 'PUT') return json(JSON.parse(String(init.body)))
    gets += 1
    return gets === 1 ? json({ name: 'Ada', email: 'ada@example.com' }) : refetch.promise
  }).restore
  renderForm()
  await screen.findByDisplayValue('Ada')

  fireEvent.input(field('Name'), { target: { value: 'Ada Lovelace' } })
  await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Save' })))

  expect(screen.getByRole('button', { name: 'Saving…' })).toBeDefined()
  expect(screen.getByRole('group')).toHaveProperty('disabled', true)

  await act(async () => refetch.resolve(json({ name: 'Ada Lovelace', email: 'ada@example.com' })))

  expect(screen.getByRole('button', { name: 'Save' })).toHaveProperty('disabled', true)
  expect(screen.getByRole('group')).toHaveProperty('disabled', false)
  expect(field('Name').value).toBe('Ada Lovelace')
})

test('a 409 lands on the email field and keeps the values', async () => {
  restore = stubFetch((_url, init) =>
    init.method === 'PUT' ? json({}, 409) : json({ name: 'Ada', email: 'ada@example.com' }),
  ).restore
  renderForm()
  await screen.findByDisplayValue('Ada')

  fireEvent.input(field('Email'), { target: { value: 'taken@example.com' } })
  await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Save' })))

  expect(screen.getByRole('alert').textContent).toBe('This email is already in use.')
  expect(field('Email').value).toBe('taken@example.com')
})
```
