# Templates

Written from `features/tasks/` of tc96-mono, renamed to a capability `invoices` / `invoice`. Replace `@tc96/` with the repository's scope, `CollectionLayout` and `SingleLayout` with the layouts of the repository's `src/layouts/` (the templates its other pages render in; lemind has these two), `invoices` / `invoice` / `Invoices` / `Invoice` with the capability, and the vocabulary's words with the product's. The domain package (`@tc96/invoices/contract`) and the api routes (`/invoices`) must already exist: the client imports their schemas and types, it never writes its own.

Each section names the shape that needs it: **L** list and detail, **D** detail and edit, **A** action only, **G** guard or session. The flow these files make is in [layers.md](layers.md#the-data-flow-by-example).

## `functions/` — the pair, and the browser's piece (L, D, A, G)

The suffix says where the code runs; the rules and the proof are in [layers.md](layers.md#functions-three-suffixes-one-folder).

### `<c>.server.ts` — the calls to `apps/api`, server only

A read returns the value, `null` on 404, `Forbidden` on 403, and throws anything else; a write returns `'not-found'` on 404, since `null` could be a valid answer:

```ts
// features/invoices/functions/invoices.server.ts
import type { ListInvoicesQuery, UpdateInvoiceBody } from '@tc96/invoices/contract'
import { createApiClient, forbiddenFrom } from '../../core'

/** The page, or `Forbidden` when the api answers 403; any other failure throws. */
export async function listInvoices(query: ListInvoicesQuery) {
  const { data: page, error } = await createApiClient().invoices.get({ query })
  if (error?.status === 403) return forbiddenFrom(error.value)
  if (error) throw error
  return page
}

/**
 * One invoice of the active organization: the invoice, `null` when the api answers 404 (an unknown id, or an invoice
 * of another organization), or `Forbidden` on a 403. Any other failure throws, for the route's error screen.
 */
export async function getInvoice(id: number) {
  const { data: invoice, error } = await createApiClient().invoices({ id }).get()
  if (error?.status === 404) return null
  if (error?.status === 403) return forbiddenFrom(error.value)
  if (error) throw error
  return invoice
}

/** The updated invoice, `'not-found'` on a 404, `Forbidden` on a 403. Any other failure throws. */
export async function updateInvoice({ id, patch }: { id: number; patch: UpdateInvoiceBody }) {
  const { data: invoice, error } = await createApiClient().invoices({ id }).patch(patch)
  if (error?.status === 404) return 'not-found' as const
  if (error?.status === 403) return forbiddenFrom(error.value)
  if (error) throw error
  return invoice
}
```

`createApiClient`, `forbiddenFrom`, `isForbidden`, `Forbidden`, `ForbiddenReason` and `NoPermission` live in `features/core/` (`api/api-client.ts`, `api/forbidden.ts`, `components/no-permission.tsx`) and are imported through its `index.ts`, never by a deep path and never copied. The client keeps no suffix: `createServerOnlyFn` makes it safe in the core barrel, which the browser also imports. A repository whose api answers a 403 by throwing has no reader: the function throws and the route's error page shows it.

A non-Eden call (an auth route, a header relay) takes the request and the env inside the function, never at module load:

```ts
// features/<c>/functions/<c>.server.ts
import { serverEnv } from '../../../server/env'

export async function doOnApi(request: Request) {
  const { API_URL } = serverEnv()
  // build the upstream Request from the visitor's headers, call it with a timeout, translate the answer
}
```

### `<c>.functions.ts` — the server functions, the browser's door

One `createServerFn` per function of the `.server.ts`. `.validator()` is the method of the current TanStack Start docs ([Server Functions](https://tanstack.com/start/latest/docs/framework/react/guide/server-functions), read on 2026-12-07); a server function is a public endpoint, so it validates its own input with the contract's schema.

```ts
// features/invoices/functions/invoices.functions.ts
import { createServerFn } from '@tanstack/react-start'
import { listInvoicesQuery, updateInvoiceBody } from '@tc96/invoices/contract'
import { z } from 'zod'
import { getInvoice, listInvoices, updateInvoice } from './invoices.server'

export const listInvoicesFn = createServerFn({ method: 'GET' })
  .validator(listInvoicesQuery)
  .handler(async ({ data }) => listInvoices(data))

export const getInvoiceFn = createServerFn({ method: 'GET' })
  .validator(z.object({ id: z.number().int().positive() }))
  .handler(async ({ data }) => getInvoice(data.id))

const updateInvoiceInput = z.object({ id: z.number().int().positive(), patch: updateInvoiceBody })

export const updateInvoiceFn = createServerFn({ method: 'POST' })
  .validator(updateInvoiceInput)
  .handler(async ({ data }) => updateInvoice(data))
```

The `.server.ts` import is used only inside the handlers, so the browser build drops it; a function of the `.server.ts` referenced outside a handler would keep it alive and fail the build.

An action that ends in headers (A, G) sets them here, never in the `.server.ts`:

```ts
// features/<c>/functions/<c>.functions.ts
import { createServerFn } from '@tanstack/react-start'
import { getRequest, setResponseHeader } from '@tanstack/react-start/server'
import { doOnApi } from './<c>.server'

export const doFn = createServerFn({ method: 'POST' }).handler(async () => {
  setResponseHeader('cache-control', 'no-store')
  const cookies = await doOnApi(getRequest())
  if (cookies.length > 0) setResponseHeader('set-cookie', cookies)
})
```

### `<c>.client.ts` — the browser's own code, only when the feature has it

```ts
// features/invoices/functions/invoices.client.ts
const DRAFT_KEY = 'invoices:create-draft'

export const readCreateDraft = () => window.localStorage.getItem(DRAFT_KEY) ?? ''
export const writeCreateDraft = (title: string) => window.localStorage.setItem(DRAFT_KEY, title)
```

It is read through `createClientOnlyFn`, in the file that needs it; the server build drops the import, since only the callback refers to it:

```ts
// features/invoices/components/invoice-create-form.tsx (the parts that touch the draft)
import { createClientOnlyFn } from '@tanstack/react-start'
import { readCreateDraft, writeCreateDraft } from '../functions/invoices.client'

const readDraft = createClientOnlyFn(() => readCreateDraft())
const saveDraft = createClientOnlyFn((title: string) => writeCreateDraft(title))
// call them from an effect or a handler, never during render: the server render has no `window`
```

## `lib/` — the query options, the mutation options and the pure functions (L, D, G)

One key and one server function per read, shared by the loader and the route page. Every read sits under `all`, the key a mutation invalidates; the key carries every value that changes the answer.

```ts
// features/invoices/lib/invoices-queries.ts
import { queryOptions } from '@tanstack/react-query'
import type { ListInvoicesQuery } from '@tc96/invoices/contract'
import { getInvoiceFn, listInvoicesFn } from '../functions/invoices.functions'

export const invoicesQueries = {
  all: ['invoices'] as const,
  list: (search: ListInvoicesQuery) =>
    queryOptions({ queryKey: ['invoices', 'list', search], queryFn: () => listInvoicesFn({ data: search }) }),
  detail: (id: number) =>
    queryOptions({ queryKey: ['invoices', 'detail', id], queryFn: () => getInvoiceFn({ data: { id } }) }),
}
```

One `mutationOptions` per write. `onSuccess` receives the mutation's `client` in its context, so the invalidation lives here and not in each component; it returns the promise, so the mutation stays pending until the read is back. An expected refusal invalidates nothing:

```ts
// features/invoices/lib/invoices-mutations.ts
import { mutationOptions } from '@tanstack/react-query'
import type { CreateInvoiceBody, UpdateInvoiceBody } from '@tc96/invoices/contract'
import { isForbidden } from '../../core'
import { createInvoiceFn, updateInvoiceFn } from '../functions/invoices.functions'
import { invoicesQueries } from './invoices-queries'

export const invoicesMutations = {
  create: mutationOptions({
    mutationKey: ['invoices', 'create'],
    mutationFn: (body: CreateInvoiceBody) => createInvoiceFn({ data: body }),
    onSuccess: (result, _body, _onMutateResult, { client }) =>
      isForbidden(result) ? undefined : client.invalidateQueries({ queryKey: invoicesQueries.all }),
  }),
  update: mutationOptions({
    mutationKey: ['invoices', 'update'],
    mutationFn: (input: { id: number; patch: UpdateInvoiceBody }) => updateInvoiceFn({ data: input }),
    onSuccess: (result, _input, _onMutateResult, { client }) =>
      result === 'not-found' || isForbidden(result)
        ? undefined
        : client.invalidateQueries({ queryKey: invoicesQueries.all }),
  }),
}
```

The id of the URL, read once for the loader and the route page:

```ts
// features/invoices/lib/invoice-id.ts
/** The invoice id of a URL segment, or `null` when it is not a positive integer: not found, without a call. */
export function parseInvoiceId(segment: string) {
  const id = Number(segment)
  return Number.isSafeInteger(id) && id > 0 ? id : null
}
```

## `src/router.tsx` — once per app, before the first query

The app's router, not the feature's; check it before the first feature that reads through the cache:

```tsx
export function getRouter() {
  const queryClient = new QueryClient({ defaultOptions: { queries: { staleTime: 30_000 } } })
  const router = createRouter({ routeTree, context: { queryClient } satisfies RouterContext, defaultPreloadStaleTime: 0 })
  setupRouterSsrQueryIntegration({ router, queryClient })
  return router
}
```

The client is created inside `getRouter`, never at module scope. Without `staleTime`, a query the server rendered is stale at hydration and read again. 30 s is this structure's default (the docs' example too); a saved change does not wait for it, since every write invalidates its feature's queries.

## `vocabulary.ts` of the feature, and the section (L, D, A, G)

Every word of the capability's screens lives in the feature, at its root beside `index.ts`:

```ts
// features/invoices/vocabulary.ts
/** The words of the invoices screens, in pt-BR. */
export const invoicesVocabulary = {
  title: 'Faturas',
  description: 'As faturas da sua organização.',
  total: (count: number) => (count === 1 ? '1 fatura' : `${count} faturas`),
  previous: 'Anterior',
  next: 'Próxima',
  back: 'Voltar para as faturas',
  create: { label: 'Nova fatura', hint: '…', submit: 'Criar fatura', done: 'Fatura criada.', failed: '…' },
  empty: { title: 'Nenhuma fatura ainda', description: 'Crie a primeira fatura da sua organização.' },
  forbidden: 'Você não tem permissão para ver as faturas desta organização.',
  subject: 'ver as faturas',
  notFound: 'Esta fatura não existe ou não pertence à sua organização.',
  failed: 'Não foi possível carregar as faturas. Tente de novo.',
} as const
```

The app's `src/config/vocabulary.ts` keeps only the words the shell and features share (`shell`, `navigation`, `access`); the capability adds its section's label there, since the shell draws it:

```ts
// config/vocabulary.ts, inside `vocabulary.navigation`
    invoices: 'Faturas',
```

```ts
// features/shell/navigation.tsx (or config/navigation.ts), in the sections of the sidebar
  { to: '/invoices', title: vocabulary.navigation.invoices },
```

The shell owns the app's frame and its navigation; the capability adds one entry and nothing else there.

The feature's vocabulary is private: it is not exported from `index.ts`, and a test imports it by path.

## `route/` — the route pages, the search (L, D, G)

The route page reads the URL and the cache the loader filled, with the same options object, and hands the page plain props:

```tsx
// features/invoices/route/invoices-route-page.tsx
import { useSuspenseQuery } from '@tanstack/react-query'
import { getRouteApi } from '@tanstack/react-router'
import { invoicesQueries } from '../lib/invoices-queries'
import { InvoicesPage } from '../pages/invoices-page'

const route = getRouteApi('/_authed/invoices/')

export function InvoicesRoutePage() {
  const search = route.useSearch()
  const { data } = useSuspenseQuery(invoicesQueries.list(search))
  return <InvoicesPage result={data} search={search} />
}
```

```tsx
// features/invoices/route/invoice-route-page.tsx
import { useSuspenseQuery } from '@tanstack/react-query'
import { getRouteApi } from '@tanstack/react-router'
import { parseInvoiceId } from '../lib/invoice-id'
import { invoicesQueries } from '../lib/invoices-queries'
import { InvoiceSinglePage } from '../pages/invoice-single-page'

const route = getRouteApi('/_authed/invoices/$id')

export function InvoiceRoutePage() {
  const id = parseInvoiceId(route.useParams().id)
  return id === null ? <InvoiceSinglePage result={null} /> : <InvoiceQueryPage id={id} />
}

function InvoiceQueryPage({ id }: { id: number }) {
  const { data } = useSuspenseQuery(invoicesQueries.detail(id))
  return <InvoiceSinglePage result={data} />
}
```

## `pages/` — one page per state, inside a layout (L, D, G)

Each page wraps a layout of `src/layouts/`, the template a kind of page shares: `CollectionLayout` for the list and its states, `SingleLayout` for one record. The layout draws the frame (the title, the notice region, the main area) and knows no capability; the page passes it the title and the words from the vocabulary (`arch-app`, ARCH-APP-08, ARCH-APP-09).

The error page, the one way out of each failure. Its retry marks the feature's queries stale before reloading the route, or the loader would serve the cached 403 or failure again:

```tsx
// features/invoices/pages/invoice-error-page.tsx
import { useQueryClient } from '@tanstack/react-query'
import { Link, useRouter } from '@tanstack/react-router'
import { Button } from '@tc96/ui/button'
import { vocabulary } from '../../../config/vocabulary'
import { type ForbiddenReason, NoPermission } from '../../core'
import { invoicesQueries } from '../lib/invoices-queries'
import { invoicesVocabulary } from '../vocabulary'
import { CollectionLayout } from '../../../layouts/collection-layout'

export type InvoicesFailure = ForbiddenReason | 'not-found' | 'failed'

const isForbiddenReason = (failure: InvoicesFailure): failure is ForbiddenReason =>
  failure === 'no-organization' || failure === 'missing-permission' || failure === 'unknown'

export function InvoiceErrorPage({ failure }: { failure: InvoicesFailure }) {
  const router = useRouter()
  const queryClient = useQueryClient()
  const reload = async () => {
    await queryClient.invalidateQueries({ queryKey: invoicesQueries.all, refetchType: 'none' })
    await router.invalidate()
  }

  if (isForbiddenReason(failure)) {
    return (
      <CollectionLayout title={vocabulary.access.title}>
        <NoPermission
          onCheckAgain={reload}
          reason={failure}
          statement={invoicesVocabulary.forbidden}
          subject={invoicesVocabulary.subject}
        />
      </CollectionLayout>
    )
  }

  return (
    <CollectionLayout title={invoicesVocabulary.title}>
      <p data-testid="invoice-error" role="alert">
        {failure === 'not-found' ? invoicesVocabulary.notFound : invoicesVocabulary.failed}
      </p>
      {failure === 'not-found' ? (
        <Link to="/invoices">{invoicesVocabulary.back}</Link>
      ) : (
        <Button onClick={reload} type="button" variant="outline">
          {vocabulary.access.retry}
        </Button>
      )}
    </CollectionLayout>
  )
}
```

The list page picks the state from its props; it never reads the router or the cache:

```tsx
// features/invoices/pages/invoices-page.tsx
import type { InvoicePage } from '@tc96/invoices/contract'
import { type Forbidden, isForbidden } from '../../core'
import { InvoicesList } from '../components/invoices-list'
import { invoicesVocabulary } from '../vocabulary'
import { InvoiceErrorPage } from './invoice-error-page'
import { InvoicesEmptyPage } from './invoices-empty-page'
import type { InvoicesSearch } from './search'
import { CollectionLayout } from '../../../layouts/collection-layout'

type InvoicesPageProps = { result: InvoicePage | Forbidden; search: InvoicesSearch }

/** The invoices of the active organization (`/invoices`): a 403 is the error page, none is the empty page. */
export function InvoicesPage({ result, search }: InvoicesPageProps) {
  if (isForbidden(result)) return <InvoiceErrorPage failure={result.reason} />
  if (result.total === 0) return <InvoicesEmptyPage />
  return (
    <CollectionLayout description={invoicesVocabulary.description} title={invoicesVocabulary.title}>
      <InvoicesList limit={search.limit} offset={search.offset} page={result} />
    </CollectionLayout>
  )
}
```

```tsx
// features/invoices/pages/invoices-empty-page.tsx
import { Empty, EmptyContent, EmptyDescription, EmptyHeader, EmptyTitle } from '@tc96/ui/empty'
import { invoicesVocabulary } from '../vocabulary'
import { CollectionLayout } from '../../../layouts/collection-layout'

/** The screen of an organization with no invoice yet: what the screen is for, and the way to create the first. */
export function InvoicesEmptyPage() {
  return (
    <CollectionLayout description={invoicesVocabulary.description} title={invoicesVocabulary.title}>
      <Empty data-testid="invoices-empty">
        <EmptyHeader>
          <EmptyTitle>{invoicesVocabulary.empty.title}</EmptyTitle>
          <EmptyDescription>{invoicesVocabulary.empty.description}</EmptyDescription>
        </EmptyHeader>
        <EmptyContent>{/* the create form, when the capability has one */}</EmptyContent>
      </Empty>
    </CollectionLayout>
  )
}
```

```tsx
// features/invoices/pages/invoice-single-page.tsx
import { Link } from '@tanstack/react-router'
import type { Invoice } from '@tc96/invoices/contract'
import { type Forbidden, isForbidden } from '../../core'
import { SingleLayout } from '../../../layouts/single-layout'
import { invoicesVocabulary } from '../vocabulary'
import { InvoiceErrorPage } from './invoice-error-page'

/** One invoice (`/invoices/:id`); `null` and a 403 are the error page. */
export function InvoiceSinglePage({ result }: { result: Invoice | Forbidden | null }) {
  if (result === null) return <InvoiceErrorPage failure="not-found" />
  if (isForbidden(result)) return <InvoiceErrorPage failure={result.reason} />
  return (
    <SingleLayout title={result.title}>
      <div data-testid="invoice">{/* the invoice's fields and its edit control */}</div>
      <Link to="/invoices">{invoicesVocabulary.back}</Link>
    </SingleLayout>
  )
}
```

## `route/` — the search and the guard (L, D, G)

The URL's search, parsed by the route's `validateSearch`. The contract's schema already fills what the URL leaves out with its `.default()`s; keep its strictness unless the URL may carry parameters the list does not read (then `.strip()`):

```ts
// features/invoices/route/search.ts
import { listInvoicesQuery } from '@tc96/invoices/contract'
import type { z } from 'zod'

export const invoicesSearch = listInvoicesQuery
export type InvoicesSearch = z.infer<typeof invoicesSearch>
```

### The guard — a `beforeLoad` the route file mounts (G)

The guard reads the server and hands the answer to the pure decision in `lib/`, so the route file only mounts it and the decision is tested without a router:

```ts
// features/auth/lib/require-session.ts — the decision, pure
export function requireSession({ user, signInUrl }: SessionState) {
  if (!user) throw redirect({ href: signInUrl })
  return { user, signInUrl }
}

// features/auth/route/session-guard.ts — the guard
import type { ParsedLocation } from '@tanstack/react-router'
import { getSessionFn } from '../functions/auth.functions'
import { requireSession } from '../lib/require-session'

export async function authedGuard({ location }: { location: ParsedLocation }) {
  return requireSession(await getSessionFn({ data: { returnTo: location.href } }))
}

// routes/_authed/route.tsx — mounts it
export const Route = createFileRoute('/_authed')({ beforeLoad: authedGuard, component: AuthedLayout, errorComponent: SessionErrorPage })
```

A redirect-only route (the admin's home) gets a guard of its own (`homeGuard` over `leaveForHome`), never a decision written in the route file. The session is never a query: a guard reads it on each navigation, so a sign-out in another tab counts on the next one.

## `components/` (L, D, A)

The list renders the page it receives; where the page comes from is the route's business:

```tsx
// features/invoices/components/invoices-list.tsx
import { Link } from '@tanstack/react-router'
import type { InvoicePage } from '@tc96/invoices/contract'
import { invoicesVocabulary } from '../vocabulary'

type InvoicesListProps = { page: InvoicePage; limit: number; offset: number }

/** One page of invoices, each linking to its own screen, with the links to the previous and the next page. */
export function InvoicesList({ page, limit, offset }: InvoicesListProps) {
  return (
    <section className="space-y-4">
      <p className="text-muted-foreground text-sm" data-testid="invoices-total">
        {invoicesVocabulary.total(page.total)}
      </p>
      <ul className="space-y-2" data-testid="invoices">
        {page.items.map((invoice) => (
          <li key={invoice.id}>
            <Link params={{ id: String(invoice.id) }} to="/invoices/$id">
              {invoice.title}
            </Link>
          </li>
        ))}
      </ul>
      <nav className="flex gap-3">
        {offset > 0 ? (
          <Link search={{ limit, offset: Math.max(0, offset - limit) }} to="/invoices">
            {invoicesVocabulary.previous}
          </Link>
        ) : null}
        {page.hasMore ? (
          <Link search={{ limit, offset: offset + limit }} to="/invoices">
            {invoicesVocabulary.next}
          </Link>
        ) : null}
      </nav>
    </section>
  )
}
```

A control that writes calls `useMutation` with the feature's mutation options; what it invalidates is decided there. The handler treats the refusal as a value and the unexpected failure in `catch`. The schema lives in `forms/` once it outgrows the component; the validation rules are `react-form`'s. The skeleton:

```tsx
// features/invoices/components/invoice-create-form.tsx (the parts the structure decides)
import { useForm } from '@tanstack/react-form'
import { useMutation } from '@tanstack/react-query'
import { createInvoiceBody } from '@tc96/invoices/contract'
import { useState } from 'react'
import { isForbidden } from '../../core'
import { invoicesMutations } from '../lib/invoices-mutations'
import { invoicesVocabulary } from '../vocabulary'

export function InvoiceCreateForm() {
  const [failure, setFailure] = useState<string>()
  const create = useMutation(invoicesMutations.create)

  const form = useForm({
    defaultValues: { title: '' },
    validators: { onSubmit: createInvoiceBody },
    onSubmit: async ({ value, formApi }) => {
      setFailure(undefined)
      try {
        const result = await create.mutateAsync(value)
        if (isForbidden(result)) return setFailure(invoicesVocabulary.forbidden)
        formApi.reset()
        // post `invoicesVocabulary.create.done` through the notice the repository's frame offers
      } catch {
        setFailure(invoicesVocabulary.create.failed)
      }
    },
  })
  // render: <form data-testid="invoice-create-form">, the alert when `failure`, the fields, the submit button
}
```

## `hooks/` — an action whose state outlives one component (A)

Only under the rule of [layers.md](layers.md#hooks). The pure sequence stays testable with doubles; the hook only adds state:

```ts
// features/<c>/hooks/use-<verb>.ts
import { useServerFn } from '@tanstack/react-start'
import { useState } from 'react'
import { doFn } from '../functions/<c>.functions'

export type DoState = 'idle' | 'pending' | 'failed'

export async function doAndLeave(url: string, { run = () => doFn(), leave = (to: string) => window.location.assign(to) } = {}) {
  await run()
  leave(url)
}

export function useDo(url: string) {
  const run = useServerFn(doFn)
  const [state, setState] = useState<DoState>('idle')
  const start = async () => {
    setState('pending')
    try {
      await doAndLeave(url, { run: () => run() })
    } catch {
      setState('failed')
    }
  }
  return { state, run: start }
}
```

An effect that subscribes to the browser (`pageshow`, `storage`) removes its listener in its cleanup.

## `index.ts` — the door (all)

```ts
// features/invoices/index.ts
export * from './lib/invoice-id'
export * from './lib/invoices-queries'
export * from './pages/invoice-error-page'
export * from './route/invoice-route-page'
export * from './route/invoices-route-page'
export * from './route/search'
```

Exactly what a route file or a sibling feature imports, from any layer, and nothing else; `export *` only. When a sibling needs a component, a hook, a query or a wire mapping of the capability, it is added here; the sibling never imports a path inside the feature. When the barrel would close an import cycle, the route files import from `route/invoices-route.ts` (also `export *`) and nothing else does.

## Routes — one folder per route (L, D)

The folder sits under the repository's private layout (`routes/_authed/` in tc96-mono; another parent, such as a workspace segment, when the repository has one). The loader awaits the query into the cache and returns nothing: the cache owns the data, and the route page reads it.

```tsx
// routes/_authed/invoices/index.tsx
import { createFileRoute } from '@tanstack/react-router'
import { InvoiceErrorPage, InvoicesRoutePage, invoicesQueries, invoicesSearch } from '../../../features/invoices'

export const Route = createFileRoute('/_authed/invoices/')({
  validateSearch: invoicesSearch,
  loaderDeps: ({ search }) => search,
  loader: async ({ context, deps }) => {
    await context.queryClient.query(invoicesQueries.list(deps))
  },
  component: InvoicesRoutePage,
  errorComponent: () => <InvoiceErrorPage failure="failed" />,
})
```

```tsx
// routes/_authed/invoices/$id.tsx
import { createFileRoute } from '@tanstack/react-router'
import { InvoiceErrorPage, InvoiceRoutePage, invoicesQueries, parseInvoiceId } from '../../../features/invoices'

export const Route = createFileRoute('/_authed/invoices/$id')({
  loader: async ({ context, params }) => {
    const id = parseInvoiceId(params.id)
    if (id !== null) await context.queryClient.query(invoicesQueries.detail(id))
  },
  component: InvoiceRoutePage,
  errorComponent: () => <InvoiceErrorPage failure="failed" />,
})
```

When the app declares its routes in `src/routes.ts` (`@tanstack/virtual-file-routes`), each file is added there; the URL may be in the product's language, the folder keeps the capability's name:

```ts
// src/routes.ts, inside the private layout
  route('/faturas', [index('_authed/invoices/index.tsx'), route('/$id', '_authed/invoices/$id.tsx')]),
```

Never `invoices.index.tsx` or `invoices.$id.tsx`; never a sibling `invoices.tsx` layout (a shared layout is `invoices/route.tsx` with `<Outlet />`). Run `bun run build` in the app to regenerate `routeTree.gen.ts`.

## Tests

`apps/admin/test/invoices.test.ts` — the `.server.ts` functions as the server runs them (`bun test` does not run the Vite build, so a test may import a `.server.ts`):

```ts
import { afterEach, describe, expect, spyOn, test } from 'bun:test'
import { getInvoice, listInvoices } from '../src/features/invoices/functions/invoices.server'
import { inRequest, visitorRequest } from './start-request'

const cookie = 'better-auth.session_token=abc'
// Bun's `typeof fetch` also carries `preconnect`, which a test double does not need.
const answering = (response: () => Response) =>
  spyOn(globalThis, 'fetch').mockImplementation((async () => response()) as unknown as typeof fetch)
const asVisitor = <T>(run: () => Promise<T>) => inRequest(visitorRequest(cookie), run)

afterEach(() => {
  ;(globalThis.fetch as unknown as { mockRestore?: () => void }).mockRestore?.()
})

const noOrganization = () =>
  Response.json(
    { type: 'about:blank', title: 'Forbidden', status: 403, reason: 'no-organization', detail: 'No active organization' },
    { status: 403 },
  )
const failing = () => Response.json({ type: 'about:blank', title: 'Internal server error', status: 500 }, { status: 500 })

describe('listInvoices', () => {
  test('returns the page', async () => {
    answering(() => Response.json({ items: [], total: 0, hasMore: false }))
    expect(await asVisitor(() => listInvoices({ limit: 20, offset: 0 }))).toMatchObject({ total: 0 })
  })

  test('returns the forbidden state on a 403, with its reason', async () => {
    answering(noOrganization)
    expect(await asVisitor(() => listInvoices({ limit: 20, offset: 0 }))).toEqual({
      forbidden: true,
      reason: 'no-organization',
    })
  })

  test('throws any other error', async () => {
    answering(failing)
    await expect(asVisitor(() => listInvoices({ limit: 20, offset: 0 }))).rejects.toBeDefined()
  })
})

describe('getInvoice', () => {
  test('returns null on a 404', async () => {
    answering(() => Response.json({ type: 'about:blank', title: 'Not Found', status: 404 }, { status: 404 }))
    expect(await asVisitor(() => getInvoice(9))).toBeNull()
  })
})
```

One rule per test: a title with "and" is two tests, so each maps to one scenario.

`apps/admin/test/invoices-lib.test.ts` — the query keys, what each write invalidates, and the pure functions:

```ts
import { describe, expect, spyOn, test } from 'bun:test'
import { QueryClient } from '@tanstack/react-query'
import { parseInvoiceId } from '../src/features/invoices/lib/invoice-id'
import { invoicesMutations } from '../src/features/invoices/lib/invoices-mutations'
import { invoicesQueries } from '../src/features/invoices/lib/invoices-queries'

describe('parseInvoiceId', () => {
  test('reads a positive integer', () => {
    expect(parseInvoiceId('7')).toBe(7)
  })

  test.each(['abc', '0', '-1', '1.5', ''])('is null for %p', (segment) => {
    expect(parseInvoiceId(segment)).toBeNull()
  })
})

describe('invoicesQueries', () => {
  test('a list key carries the page, so another page is another entry', () => {
    expect([...invoicesQueries.list({ limit: 20, offset: 20 }).queryKey]).toEqual(['invoices', 'list', { limit: 20, offset: 20 }])
  })

  test('every read sits under the key a mutation invalidates', () => {
    expect(invoicesQueries.detail(1).queryKey[0]).toBe(invoicesQueries.all[0])
  })
})

const patch = { id: 1, patch: { title: 'Abril' } }

// Runs a mutation's `onSuccess` with a client whose invalidation is observed.
const afterSaving = async (options: { onSuccess?: unknown }, result: unknown, variables: unknown) => {
  const client = new QueryClient()
  const invalidate = spyOn(client, 'invalidateQueries')
  await (options.onSuccess as (...args: unknown[]) => unknown)?.(result, variables, undefined, { client })
  return invalidate
}

describe('invoicesMutations', () => {
  test('a saved change invalidates every invoices read', async () => {
    const invalidate = await afterSaving(invoicesMutations.update, { id: 1, title: 'Abril' }, patch)
    expect(invalidate).toHaveBeenCalledWith({ queryKey: invoicesQueries.all })
  })

  test('a refusal invalidates nothing', async () => {
    expect(await afterSaving(invoicesMutations.update, 'not-found', patch)).not.toHaveBeenCalled()
  })
})
```

The app's page test file renders each page of a state inside a bare router and a `QueryClientProvider` (the forms and the error page's retry use the client); add one `describe` per page:

```tsx
const inRouter = (page: ReactNode) => {
  const router = createRouter({ routeTree: createRootRoute(), history: createMemoryHistory() })
  return renderToStaticMarkup(
    <QueryClientProvider client={new QueryClient()}>
      <RouterContextProvider router={router}>{page}</RouterContextProvider>
    </QueryClientProvider>,
  )
}

describe('InvoicesPage', () => {
  test('lists the invoices under the title, each linking to its own screen', () => {
    const html = inRouter(<InvoicesPage result={page([invoice(1, 'Março')])} search={{ limit: 20, offset: 0 }} />)
    expect(html).toContain('>Faturas</h1>')
    expect(html).toContain('href="/invoices/1"')
  })

  test('is the empty page when the organization has none', () => {
    expect(inRouter(<InvoicesPage result={page([])} search={{ limit: 20, offset: 0 }} />)).toContain('data-testid="invoices-empty"')
  })

  test('is the error page on a 403, with the reason', () => {
    expect(inRouter(<InvoicesPage result={forbidden('missing-permission')} search={{ limit: 20, offset: 0 }} />)).toContain(
      '>Sem permissão</h1>',
    )
  })
})
```

The route pages (`*-route-page.tsx`) read the router and the cache; they are proved by the journey, not by a render test.

## `test-cases/<area>/invoices.md` (or `test-cases/invoices/<topic>.md`)

```markdown
# <Area> · Faturas

Origin: `.specs/features/<ID>/spec.md` (AC-1 … AC-n).

| ID | Scenario | Origin | Type | Level | Priority | Tags | Proof |
| --- | --- | --- | --- | --- | --- | --- | --- |
| INV-LIST-01 | A lista mostra as faturas da organização ativa | <ID> AC-1 | automated | integration | critical | smoke | `apps/admin/test/<page test file>::InvoicesPage > lists the invoices under the title, each linking to its own screen` |
| INV-LIST-02 | Uma organização sem fatura vê a página vazia | <ID> AC-2 | automated | integration | high | regression | `apps/admin/test/<page test file>::InvoicesPage > is the empty page when the organization has none` |
| INV-LIST-03 | Um 403 vira a página "Sem permissão", nunca o error boundary | <ID> AC-n | automated | integration | critical | security | `apps/admin/test/invoices.test.ts::listInvoices > returns the forbidden state on a 403, with its reason` |
| INV-LIST-04 | Uma fatura de outra organização responde "não encontrada" | <ID> AC-n | automated | integration | critical | security | `apps/admin/test/invoices.test.ts::getInvoice > returns null on a 404` |
| INV-LIST-05 | Uma falha do api oferece "Tentar de novo" | <ID> AC-n | automated | integration | normal | regression | |

## Lacunas

- INV-LIST-05: <why there is no proof>. Decide: <who>.
```

The scenario titles follow the repository's language (`test-cases/` is pt-BR in tc96-mono); IDs are stable and never reused.

## `apps/playwright/src/invoices/`

The capability's specs sit in `apps/playwright/src/<c>/`, beside one fixtures file, with the config's `testDir: 'src'` (the older `src/e2e/<c>/` still runs). One spec per journey; each test gets its own account and organization, so no test sees another's data.

```ts
// apps/playwright/src/invoices/invoices-fixtures.ts
import { type Account, test as base, expect, newAccount } from '../fixtures'

type InvoicesFixtures = {
  /** A new account signed in on the page's context, owner of a new organization; removed after the test. */
  owner: Account
  /** A new account signed in on the page's context, member of no organization: the routes answer it 403. */
  outsider: Account
  /** Creates an invoice in the owner's organization through the api, as the owner. */
  createInvoice: (title: string) => Promise<{ id: number; title: string }>
}

export const test = base.extend<InvoicesFixtures>({
  owner: async ({ page, signUpThroughApi, createOrganization, cleanupUser }, use) => {
    const account = newAccount()
    await signUpThroughApi(account, page.request)
    await createOrganization(page.request)
    await use(account)
    await cleanupUser(account.email)
  },
  outsider: async ({ page, signUpThroughApi, cleanupUser }, use) => {
    const account = newAccount()
    await signUpThroughApi(account, page.request)
    await use(account)
    await cleanupUser(account.email)
  },
  createInvoice: async ({ page, env, owner: _owner }, use) => {
    await use(async (title) => {
      const created = await page.request.post(`${env.apiUrl}/invoices`, { data: { title } })
      expect(created.status(), await created.text()).toBe(201)
      return created.json()
    })
  },
})

export { expect }
```

```ts
// apps/playwright/src/invoices/create-invoice.e2e.ts
import { reactHydrated } from '../fixtures'
import { expect, test } from './invoices-fixtures'

test.use({ storageState: { cookies: [], origins: [] } })

test('submitting the form creates the invoice, which the list shows from the api', { tag: '@invoices' }, async ({ page, env, owner: _owner }) => {
  await page.goto(`${env.adminUrl}/invoices`)
  const submit = page.getByRole('button', { name: 'Criar fatura' })
  await reactHydrated(submit)
  await page.getByLabel('Nova fatura').fill('Fatura E2E')
  await submit.click()

  await expect(page.getByRole('status')).toContainText('Fatura criada.')
  await page.reload()
  await expect(page.getByTestId('invoices').getByRole('link', { name: 'Fatura E2E' })).toBeVisible()
})
```

What only the browser proves, one spec each: the form's submit, the box or button that saves, the link to one item (the route pages read the router and the cache), the 403 page delivered through the cache, and the error page's check-again after the cause is fixed. A spec is `*.e2e.ts`, never `*.spec.ts`; data through the api and removed through the fixtures, never raw SQL. Before calling a proof done, break the rule it proves (drop the invalidation, the `refetchType: 'none'`) and see it fail. The journey itself is `playwright-build`'s.
