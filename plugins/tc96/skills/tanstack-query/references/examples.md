---
description: The canonical code of the tanstack-query skill, one resource (invoices) read and written with TanStack Query v5 (HTTP helper and client, keys and queryOptions, a paginated list, a detail that can be disabled, mutations with invalidation and an optimistic update, an infinite feed, Suspense, SSR hydration) and their tests, each section naming the TSQ-* rules it applies.
---

# TanStack Query examples

The shape of the code the skill writes and the review compares against,
checked on @tanstack/react-query 5.108.9, @tanstack/react-router 1.171.0, @tanstack/router-plugin 1.170.1, @tanstack/router-cli 1.168.2, react 19.3.1, react-error-boundary 6.1.7, zod 4.6.7, vite 8.4.4 and typescript 5.9.3, with `tsr generate`, `tsc --noEmit`, `vite build` and `bun test` (bun 1.5.0-canary.1). The app is one resource, invoices, served by
`/api/invoices`. Names (`invoices`, `/api/...`) are placeholders; the
structure is what write mode copies. A project file that differs wins (step 1
of the skill); a departure the project's docs require goes under `Open`. The
routes that load these queries are in
[tanstack-router examples](../../tanstack-router/references/examples.md); an
Eden client in place of `fetch` is in
[elysia examples](../../elysia/references/examples.md) § 5.

## Contents

1. HTTP helper and the client
2. Schemas, keys and queryOptions
3. A paginated list
4. A detail that can be disabled
5. Mutations: invalidation and an optimistic update
6. An infinite feed
7. Parallel Suspense and its retry boundary
8. SSR: prefetch, dehydrate, hydrate
9. Tests with no network

## 1. HTTP helper and the client

Rules: `TSQ-BASE-01`, `TSQ-BASE-05`, `TSQ-CACHE-01`, `TSQ-SSR-04`. The helper
throws on any status that is not `ok`, so an error body never reaches the
cache as data. The client sets `staleTime` once for the app, and retries only
server errors: a 404 answers at once instead of after three retries. The
browser keeps one client for the app; the server makes one per request.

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
  })
  if (!response.ok) throw new HttpError(response.status, url)
  return response.status === 204 ? null : response.json()
}
```

`src/lib/query-client.ts`:

```ts
import { isServer, QueryClient } from '@tanstack/react-query'
import { HttpError } from './http'

export function makeQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        staleTime: 60_000,
        retry: (failureCount, error) =>
          !(error instanceof HttpError && error.status < 500) && failureCount < 3,
      },
    },
  })
}

let browserQueryClient: QueryClient | undefined

export function getQueryClient() {
  if (isServer) return makeQueryClient()
  browserQueryClient ??= makeQueryClient()
  return browserQueryClient
}
```

## 2. Schemas, keys and queryOptions

Rules: `TSQ-BASE-02`, `TSQ-BASE-03`, `TSQ-BASE-04`, `TSQ-BASE-06`,
`TSQ-BASE-09`, `TSQ-CACHE-04`, `TSQ-PATTERN-08`, `TSQ-SSR-10`. One key factory
gives every key its place in `['invoices', scope, params]`, so a mutation can
invalidate a whole scope by prefix. Each `queryFn` reads only what is in its
key, passes the `signal`, and returns the parsed response; a missing invoice is
`null`, not `undefined`. Dates stay ISO strings in the cache and become `Date`
in the component. Every query used in more than one place is an exported
`queryOptions`.

`src/invoices/invoice.ts`:

```ts
import { z } from 'zod'

export const invoiceSchema = z.object({
  id: z.uuid(),
  customer: z.string(),
  amount: z.int().positive(),
  paid: z.boolean(),
  issuedAt: z.iso.datetime(),
})
export type Invoice = z.infer<typeof invoiceSchema>

export const invoicePageSchema = z.object({
  items: z.array(invoiceSchema),
  total: z.int().nonnegative(),
  hasMore: z.boolean(),
})
export type InvoicePage = z.infer<typeof invoicePageSchema>

export const invoiceFeedPageSchema = z.object({
  items: z.array(invoiceSchema),
  nextCursor: z.string().nullable(),
  previousCursor: z.string().nullable(),
})

export const newInvoiceSchema = invoiceSchema.pick({ customer: true, amount: true })
export type NewInvoice = z.infer<typeof newInvoiceSchema>

export const invoiceStatuses = ['all', 'paid', 'open'] as const
export type InvoiceFilters = { page: number; status: (typeof invoiceStatuses)[number] }
```

`src/invoices/invoices.queries.ts`:

```ts
import { infiniteQueryOptions, queryOptions } from '@tanstack/react-query'
import { HttpError, request } from '../lib/http'
import {
  type InvoiceFilters,
  invoiceFeedPageSchema,
  invoicePageSchema,
  invoiceSchema,
} from './invoice'

export const invoiceKeys = {
  all: ['invoices'] as const,
  lists: () => [...invoiceKeys.all, 'list'] as const,
  list: (filters: InvoiceFilters) => [...invoiceKeys.lists(), filters] as const,
  details: () => [...invoiceKeys.all, 'detail'] as const,
  detail: (id: string) => [...invoiceKeys.details(), id] as const,
  feed: () => [...invoiceKeys.all, 'feed'] as const,
}

export function invoiceListOptions(filters: InvoiceFilters) {
  return queryOptions({
    queryKey: invoiceKeys.list(filters),
    queryFn: async ({ signal }) => {
      const search = new URLSearchParams({ page: String(filters.page), status: filters.status })
      return invoicePageSchema.parse(await request(`/api/invoices?${search}`, { signal }))
    },
  })
}

export function invoiceOptions(id: string) {
  return queryOptions({
    queryKey: invoiceKeys.detail(id),
    queryFn: async ({ signal }) => {
      try {
        return invoiceSchema.parse(await request(`/api/invoices/${id}`, { signal }))
      } catch (error) {
        if (error instanceof HttpError && error.status === 404) return null
        throw error
      }
    },
  })
}

export function invoiceFeedOptions() {
  return infiniteQueryOptions({
    queryKey: invoiceKeys.feed(),
    queryFn: async ({ pageParam, signal }) => {
      const search = pageParam ? `?cursor=${encodeURIComponent(pageParam)}` : ''
      return invoiceFeedPageSchema.parse(await request(`/api/invoices/feed${search}`, { signal }))
    },
    initialPageParam: null as string | null,
    getNextPageParam: (page) => page.nextCursor,
    getPreviousPageParam: (page) => page.previousCursor,
    maxPages: 10,
  })
}
```

## 3. A paginated list

Rules: `TSQ-PATTERN-04`, `TSQ-CACHE-08`, `TSQ-BASE-07`, `TSQ-BASE-08`,
`TSQ-CACHE-05`, `TSQ-PATTERN-14`. The page is in the key and the previous page
stays on screen while the next loads; "Next" is disabled while the data shown
is that placeholder. The loading branch tells offline (`paused`) from
loading. The `select` is a function outside the component, and the result is
destructured without a rest element. In a routed app the page lives in the
URL instead of `useState` (tanstack-router examples § 5).

`src/invoices/invoice-list.tsx`:

```tsx
import { keepPreviousData, useQuery } from '@tanstack/react-query'
import { useState } from 'react'
import type { InvoicePage } from './invoice'
import { invoiceListOptions } from './invoices.queries'

const selectOpenTotal = (page: InvoicePage) =>
  page.items.filter((invoice) => !invoice.paid).reduce((sum, invoice) => sum + invoice.amount, 0)

export function InvoiceList() {
  const [page, setPage] = useState(1)
  const { data, isLoading, isError, isPlaceholderData, fetchStatus } = useQuery({
    ...invoiceListOptions({ page, status: 'all' }),
    placeholderData: keepPreviousData,
  })
  const { data: openTotal } = useQuery({
    ...invoiceListOptions({ page, status: 'all' }),
    select: selectOpenTotal,
  })

  if (isLoading && fetchStatus === 'paused') return <p>You are offline.</p>
  if (isLoading) return <p>Loading invoices…</p>
  if (isError || !data) return <p role="alert">The invoices could not be loaded.</p>

  return (
    <section aria-busy={isPlaceholderData}>
      <p>Open on this page: {openTotal}</p>
      <ul>
        {data.items.map((invoice) => (
          <li key={invoice.id}>
            {invoice.customer}: {invoice.amount}
          </li>
        ))}
      </ul>
      <button type="button" disabled={page === 1} onClick={() => setPage((p) => p - 1)}>
        Previous
      </button>
      <button
        type="button"
        disabled={isPlaceholderData || !data.hasMore}
        onClick={() => setPage((p) => p + 1)}
      >
        Next
      </button>
    </section>
  )
}
```

## 4. A detail that can be disabled

Rules: `TSQ-BASE-07`, `TSQ-BASE-08`, `TSQ-BASE-04`, `TSQ-CACHE-04`. With no
`id` the query is disabled and stays `pending` + `idle`, so the spinner reads
`isLoading`, never `isPending`. `null` from the `queryFn` is the "does not
exist" branch. The ISO date becomes a `Date` only in render.

`src/invoices/invoice-detail.tsx`:

```tsx
import { useQuery } from '@tanstack/react-query'
import { useSetInvoicePaid } from './invoices.mutations'
import { invoiceOptions } from './invoices.queries'

export function InvoiceDetail({ id }: { id: string | undefined }) {
  const { data: invoice, isLoading, isError, fetchStatus } = useQuery({
    ...invoiceOptions(id ?? ''),
    enabled: id !== undefined,
  })
  const setPaid = useSetInvoicePaid()

  if (!id) return <p>Pick an invoice.</p>
  if (isLoading && fetchStatus === 'paused') return <p>You are offline.</p>
  if (isLoading) return <p>Loading…</p>
  if (isError) return <p role="alert">The invoice could not be loaded.</p>
  if (!invoice) return <p>This invoice does not exist.</p>

  return (
    <article>
      <h1>{invoice.customer}</h1>
      <p>Issued {new Date(invoice.issuedAt).toLocaleDateString()}</p>
      <label>
        <input
          type="checkbox"
          checked={invoice.paid}
          onChange={(event) => setPaid.mutate({ id: invoice.id, paid: event.target.checked })}
        />
        Paid
      </label>
    </article>
  )
}
```

## 5. Mutations: invalidation and an optimistic update

Rules: `TSQ-MUT-01` to `TSQ-MUT-03`, `TSQ-MUT-06` to `TSQ-MUT-11`. Writes go
through `useMutation`; the options are built by a function that takes the
client, so the hook and the tests share them (`mutationOptions`). Creating
writes the returned invoice into its detail entry and returns the
invalidation of the lists. Marking paid updates the detail optimistically: it
cancels in-flight reads, keeps the snapshot in the `onMutate` return, restores
it on error only when it exists, and returns the invalidation in `onSettled`.
Writes to the same invoices share a `scope`, so they run one at a time. The
client comes from `useQueryClient()`, which works on every v5, not from the
callbacks' `context.client`. What belongs to the screen (moving on after the
save) goes in the callbacks passed to `mutate`.

`src/invoices/invoices.mutations.ts`:

```ts
import { mutationOptions, type QueryClient, useMutation, useQueryClient } from '@tanstack/react-query'
import { request } from '../lib/http'
import { invoiceSchema, type NewInvoice } from './invoice'
import { invoiceKeys, invoiceOptions } from './invoices.queries'

export function createInvoiceOptions(queryClient: QueryClient) {
  return mutationOptions({
    mutationFn: async (input: NewInvoice) =>
      invoiceSchema.parse(await request('/api/invoices', { method: 'POST', body: JSON.stringify(input) })),
    onSuccess: (created) => {
      queryClient.setQueryData(invoiceOptions(created.id).queryKey, created)
      return queryClient.invalidateQueries({ queryKey: invoiceKeys.lists() })
    },
  })
}

export function useCreateInvoice() {
  return useMutation(createInvoiceOptions(useQueryClient()))
}

type PaidChange = { id: string; paid: boolean }

export function setInvoicePaidOptions(queryClient: QueryClient) {
  return mutationOptions({
    mutationFn: async ({ id, paid }: PaidChange) =>
      invoiceSchema.parse(
        await request(`/api/invoices/${id}`, { method: 'PATCH', body: JSON.stringify({ paid }) }),
      ),
    scope: { id: 'invoice-paid' },
    onMutate: async ({ id, paid }: PaidChange) => {
      const key = invoiceOptions(id).queryKey
      await queryClient.cancelQueries({ queryKey: key })
      const previous = queryClient.getQueryData(key)
      queryClient.setQueryData(key, (old) => (old ? { ...old, paid } : old))
      return { key, previous }
    },
    onError: (_error, _change, onMutateResult) => {
      if (!onMutateResult) return
      queryClient.setQueryData(onMutateResult.key, onMutateResult.previous)
    },
    onSettled: (_data, _error, { id }) =>
      Promise.all([
        queryClient.invalidateQueries({ queryKey: invoiceOptions(id).queryKey }),
        queryClient.invalidateQueries({ queryKey: invoiceKeys.lists() }),
      ]),
  })
}

export function useSetInvoicePaid() {
  return useMutation(setInvoicePaidOptions(useQueryClient()))
}
```

`src/invoices/new-invoice-form.tsx`:

```tsx
import { useCreateInvoice } from './invoices.mutations'

export function NewInvoiceForm({ onCreated }: { onCreated: (id: string) => void }) {
  const create = useCreateInvoice()

  return (
    <form
      onSubmit={(event) => {
        event.preventDefault()
        const form = new FormData(event.currentTarget)
        create.mutate(
          { customer: String(form.get('customer')), amount: Number(form.get('amount')) },
          { onSuccess: (created) => onCreated(created.id) },
        )
      }}
    >
      <input name="customer" required />
      <input name="amount" type="number" min={1} required />
      <button type="submit" disabled={create.isPending}>
        {create.isPending ? 'Saving…' : 'Save'}
      </button>
      {create.isError && <p role="alert">The invoice was not saved.</p>}
    </form>
  )
}
```

## 6. An infinite feed

Rules: `TSQ-PATTERN-07`, `TSQ-PATTERN-08`. The observer asks for the next page
only when there is one and none is in flight. `maxPages` with
`getPreviousPageParam` (§ 2) bounds what a refetch reloads and lets the user
scroll back to a dropped page.

`src/invoices/invoice-feed.tsx`:

```tsx
import { useInfiniteQuery } from '@tanstack/react-query'
import { useEffect, useRef } from 'react'
import { invoiceFeedOptions } from './invoices.queries'

export function InvoiceFeed() {
  const { data, hasNextPage, isFetchingNextPage, fetchNextPage } = useInfiniteQuery(invoiceFeedOptions())
  const sentinel = useRef<HTMLLIElement>(null)

  useEffect(() => {
    const node = sentinel.current
    if (!node) return
    const observer = new IntersectionObserver(([entry]) => {
      if (entry?.isIntersecting && hasNextPage && !isFetchingNextPage) void fetchNextPage()
    })
    observer.observe(node)
    return () => observer.disconnect()
  }, [hasNextPage, isFetchingNextPage, fetchNextPage])

  return (
    <ul>
      {data?.pages.flatMap((page) => page.items).map((invoice) => (
        <li key={invoice.id}>{invoice.customer}</li>
      ))}
      <li ref={sentinel}>{isFetchingNextPage ? 'Loading more…' : null}</li>
    </ul>
  )
}
```

## 7. Parallel Suspense and its retry boundary

Rules: `TSQ-SSR-02`, `TSQ-SSR-03`. Two independent reads in one component go
through `useSuspenseQueries`, so they start together. "Try again" resets the
queries' errors through `QueryErrorResetBoundary` before the boundary
re-renders; the Error Boundary itself is `REACT-ASYNC-08`.

`src/invoices/invoice-summary.tsx`:

```tsx
import { QueryErrorResetBoundary, useSuspenseQueries } from '@tanstack/react-query'
import { Suspense } from 'react'
import { ErrorBoundary } from 'react-error-boundary'
import { invoiceListOptions, invoiceOptions } from './invoices.queries'

function Summary({ id }: { id: string }) {
  const [{ data: invoice }, { data: openInvoices }] = useSuspenseQueries({
    queries: [invoiceOptions(id), invoiceListOptions({ page: 1, status: 'open' })],
  })
  return (
    <p>
      {invoice?.customer ?? 'Unknown invoice'}: {openInvoices.total} open
    </p>
  )
}

export function InvoiceSummary({ id }: { id: string }) {
  return (
    <QueryErrorResetBoundary>
      {({ reset }) => (
        <ErrorBoundary
          onReset={reset}
          fallbackRender={({ resetErrorBoundary }) => (
            <button type="button" onClick={resetErrorBoundary}>
              Try again
            </button>
          )}
        >
          <Suspense fallback={<p>Loading…</p>}>
            <Summary id={id} />
          </Suspense>
        </ErrorBoundary>
      )}
    </QueryErrorResetBoundary>
  )
}
```

## 8. SSR: prefetch, dehydrate, hydrate

Rules: `TSQ-SSR-04`, `TSQ-SSR-05`, `TSQ-SSR-07`. The server builds a new
client per request, prefetches, and sends `dehydrate()`; the client reads it
through `HydrationBoundary`, never as `initialData`. The client's `staleTime`
from § 1 is above `0`, so nothing the server fetched is fetched again at
hydration. On a version where `prefetchQuery` is deprecated, the same line is
`await queryClient.query(options).catch(() => {})`.

`src/invoices/ssr.tsx`:

```tsx
import { dehydrate, HydrationBoundary, QueryClientProvider, type DehydratedState } from '@tanstack/react-query'
import type { ReactNode } from 'react'
import { getQueryClient, makeQueryClient } from '../lib/query-client'
import { invoiceListOptions } from './invoices.queries'

export async function loadInvoicesPage() {
  const queryClient = makeQueryClient()
  await queryClient.prefetchQuery(invoiceListOptions({ page: 1, status: 'all' }))
  return { dehydratedState: dehydrate(queryClient) }
}

export function Providers({ state, children }: { state: DehydratedState; children: ReactNode }) {
  return (
    <QueryClientProvider client={getQueryClient()}>
      <HydrationBoundary state={state}>{children}</HydrationBoundary>
    </QueryClientProvider>
  )
}
```

## 9. Tests with no network

Rules: `TSQ-BASE-03`, `TSQ-BASE-04`, `TSQ-BASE-05`, `TSQ-BASE-06`,
`TSQ-MUT-10`, `TSQ-MUT-11`. `fetch` is replaced for each test and restored
after it. Queries run through `fetchQuery` and mutations through a
`MutationObserver` on the same options the hooks use, so no component is
rendered. Each failure the rules name has a test: a 500 is an error, a 404 is
`null`, a wrong shape fails, two filters do not share data, a 4xx is not
retried, and a failed optimistic change restores the previous value.

`src/invoices/invoices.queries.test.ts`:

```ts
import { afterEach, expect, mock, test } from 'bun:test'
import { MutationObserver, QueryClient } from '@tanstack/react-query'
import { HttpError } from '../lib/http'
import { makeQueryClient } from '../lib/query-client'
import type { Invoice } from './invoice'
import { setInvoicePaidOptions } from './invoices.mutations'
import { invoiceListOptions, invoiceOptions } from './invoices.queries'

const realFetch = globalThis.fetch
afterEach(() => {
  globalThis.fetch = realFetch
})

function answer(status: number, body?: unknown) {
  const handler = mock(async () =>
    body === undefined ? new Response(null, { status }) : Response.json(body, { status }),
  )
  globalThis.fetch = handler as unknown as typeof fetch
  return handler
}

const invoice = (overrides: Partial<Invoice> = {}): Invoice => ({
  id: crypto.randomUUID(),
  customer: 'ACME',
  amount: 1500,
  paid: false,
  issuedAt: '2026-12-01T10:00:00Z',
  ...overrides,
})

const client = () => new QueryClient({ defaultOptions: { queries: { retry: false } } })

test('a server error is a query error, not cached data', async () => {
  answer(500, { title: 'boom' })
  await expect(client().fetchQuery(invoiceOptions(crypto.randomUUID()))).rejects.toBeInstanceOf(HttpError)
})

test('a missing invoice resolves null', async () => {
  answer(404, { title: 'not found' })
  expect(await client().fetchQuery(invoiceOptions(crypto.randomUUID()))).toBeNull()
})

test('a response of the wrong shape fails the query', async () => {
  answer(200, { id: 1 })
  await expect(client().fetchQuery(invoiceOptions(crypto.randomUUID()))).rejects.toThrow()
})

test('two filters are two cache entries', async () => {
  const queryClient = client()
  answer(200, { items: [invoice({ paid: true })], total: 1, hasMore: false })
  await queryClient.fetchQuery(invoiceListOptions({ page: 1, status: 'paid' }))
  answer(200, { items: [], total: 0, hasMore: false })
  await queryClient.fetchQuery(invoiceListOptions({ page: 1, status: 'open' }))
  expect(queryClient.getQueryData(invoiceListOptions({ page: 1, status: 'paid' }).queryKey)?.total).toBe(1)
  expect(queryClient.getQueryData(invoiceListOptions({ page: 1, status: 'open' }).queryKey)?.total).toBe(0)
})

test('client errors are not retried, server errors are', () => {
  const retry = makeQueryClient().getDefaultOptions().queries?.retry
  if (typeof retry !== 'function') throw new Error('retry is not a function')
  expect(retry(0, new HttpError(404, '/api/invoices/x'))).toBe(false)
  expect(retry(0, new HttpError(503, '/api/invoices/x'))).toBe(true)
  expect(retry(3, new HttpError(503, '/api/invoices/x'))).toBe(false)
})

test('a failed optimistic change restores the previous value', async () => {
  const queryClient = client()
  const original = invoice()
  queryClient.setQueryData(invoiceOptions(original.id).queryKey, original)
  answer(500, { title: 'boom' })

  const observer = new MutationObserver(queryClient, setInvoicePaidOptions(queryClient))
  await expect(observer.mutate({ id: original.id, paid: true })).rejects.toBeInstanceOf(HttpError)

  expect(queryClient.getQueryData(invoiceOptions(original.id).queryKey)).toEqual(original)
})

test('an optimistic change shows before the server answers', async () => {
  const queryClient = client()
  const original = invoice()
  queryClient.setQueryData(invoiceOptions(original.id).queryKey, original)
  let release = () => {}
  globalThis.fetch = (() =>
    new Promise<Response>((resolve) => {
      release = () => resolve(Response.json({ ...original, paid: true }))
    })) as unknown as typeof fetch

  const observer = new MutationObserver(queryClient, setInvoicePaidOptions(queryClient))
  const done = observer.mutate({ id: original.id, paid: true })
  await Bun.sleep(0)
  expect(queryClient.getQueryData(invoiceOptions(original.id).queryKey)?.paid).toBe(true)
  release()
  await done
})
```
