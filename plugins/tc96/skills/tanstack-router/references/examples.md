---
description: The canonical code of the tanstack-router skill, one small app on TanStack Router v1 with file-based routes (plugin config, router and typed context, an auth guard, a login with a safe redirect, a list with search params and a Query loader, a component outside the route file, a detail with not-found and retry, a form that blocks leaving) and its tests, each section naming the TSR-* rules it applies.
---

# TanStack Router examples

The shape of the code the skill writes and the review compares against,
checked on @tanstack/react-query 5.108.9, @tanstack/react-router 1.171.0, @tanstack/router-plugin 1.170.1, @tanstack/router-cli 1.168.2, react 19.3.1, react-error-boundary 6.1.7, zod 4.6.7, vite 8.4.4 and typescript 5.9.3, with `tsr generate`, `tsc --noEmit`, `vite build` and `bun test` (bun 1.5.0-canary.1). The app shows invoices behind a sign-in. The queries it
loads (`invoiceListOptions`, `invoiceOptions`) and the mutation it calls are
in [tanstack-query examples](../../tanstack-query/references/examples.md)
§§ 2 and 5. Names are placeholders; the structure is what write mode copies.
A project file that differs wins (step 1 of the skill); a departure the
project's docs require goes under `Open`.

The route files, under `src/routes/`:

```text
__root.tsx                         root, typed context
login.tsx                          /login
_authed.tsx                        pathless guard
_authed/invoices/route.tsx         /invoices layout, not-found screen
_authed/invoices/index.tsx         /invoices list, search params, loader
_authed/invoices/$invoiceId.tsx    /invoices/$invoiceId
_authed/invoices/new.tsx           /invoices/new
_authed/invoices/-components/      helpers, not routes
```

## Contents

1. The plugin and the generated tree
2. The router, the root and the context
3. The guard
4. Login and the post-login destination
5. A list: layout, search params and the loader
6. A component outside the route file
7. A detail: not found and retry
8. A form that blocks leaving
9. Tests with no browser

## 1. The plugin and the generated tree

Rules: `TSR-FILE-03`, `TSR-FILE-05`, `TSR-SPLIT-01`, `TSR-SPLIT-06`. The router
plugin runs before the React plugin and splits each route's components into a
chunk, leaving `loader`, `beforeLoad` and `validateSearch` in the main one.
`routeTree.gen.ts` is written by the plugin, or by `tsr generate` with the
CLI config, and never by hand.

`vite.config.ts`:

```ts
import { tanstackRouter } from '@tanstack/router-plugin/vite'
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

export default defineConfig({
  plugins: [
    tanstackRouter({
      target: 'react',
      autoCodeSplitting: true,
      codeSplittingOptions: {
        defaultBehavior: [['component', 'pendingComponent', 'errorComponent', 'notFoundComponent']],
      },
    }),
    react(),
  ],
})
```

`tsr.config.json`:

```json
{ "routesDirectory": "./src/routes", "generatedRouteTree": "./src/routeTree.gen.ts", "target": "react" }
```

## 2. The router, the root and the context

Rules: `TSR-CTX-02`, `TSR-CTX-03`, `TSR-CTX-05`, `TSR-CTX-06`, `TSR-CTX-08`,
`TSR-LOAD-09`, `TSR-LOAD-14`, `TSR-NAV-02`. The root declares exactly what
`createRouter` receives: the `queryClient` and the auth state. Auth comes from
a hook, so the router holds a placeholder and `<RouterProvider>` passes the
real value; a change of user re-runs the guards with `router.invalidate()`.
With Query in the loaders, `defaultPreloadStaleTime: 0` leaves freshness to
Query. Every route has an error screen through `defaultErrorComponent`.

`src/auth.tsx`:

```tsx
import { createContext, type ReactNode, useContext, useState } from 'react'

export type User = { id: string; name: string }
export type Auth = {
  user: User | null
  signIn: (user: User) => void
  signOut: () => void
}

const AuthContext = createContext<Auth | null>(null)

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null)
  return (
    <AuthContext.Provider value={{ user, signIn: setUser, signOut: () => setUser(null) }}>
      {children}
    </AuthContext.Provider>
  )
}

export function useAuth() {
  const auth = useContext(AuthContext)
  if (!auth) throw new Error('useAuth needs <AuthProvider>')
  return auth
}
```

`src/routes/__root.tsx`:

```tsx
import type { QueryClient } from '@tanstack/react-query'
import { createRootRouteWithContext, Link, Outlet } from '@tanstack/react-router'
import type { Auth } from '../auth'

export type RouterContext = { queryClient: QueryClient; auth: Auth }

export const Route = createRootRouteWithContext<RouterContext>()({
  component: () => (
    <>
      <nav>
        <Link to="/invoices">Invoices</Link>
      </nav>
      <Outlet />
    </>
  ),
})
```

`src/router.tsx`:

```tsx
import { createRouter } from '@tanstack/react-router'
import { getQueryClient } from './lib/query-client'
import { routeTree } from './routeTree.gen'

export const router = createRouter({
  routeTree,
  context: { queryClient: getQueryClient(), auth: undefined! },
  defaultPreload: 'intent',
  defaultPreloadStaleTime: 0,
  defaultErrorComponent: () => <p role="alert">Something went wrong.</p>,
})

declare module '@tanstack/react-router' {
  interface Register {
    router: typeof router
  }
}
```

`src/main.tsx`:

```tsx
import { QueryClientProvider } from '@tanstack/react-query'
import { RouterProvider } from '@tanstack/react-router'
import { useEffect } from 'react'
import { createRoot } from 'react-dom/client'
import { AuthProvider, useAuth } from './auth'
import { getQueryClient } from './lib/query-client'
import { router } from './router'

function InnerApp() {
  const auth = useAuth()

  useEffect(() => {
    void router.invalidate()
  }, [auth.user])

  return <RouterProvider router={router} context={{ auth }} />
}

const root = document.getElementById('root')
if (!root) throw new Error('missing #root')

createRoot(root).render(
  <QueryClientProvider client={getQueryClient()}>
    <AuthProvider>
      <InnerApp />
    </AuthProvider>
  </QueryClientProvider>,
)
```

## 3. The guard

Rules: `TSR-LOAD-06`, `TSR-NAV-10`, `TSR-CTX-04`, `TSR-CTX-07`,
`TSR-ROUTE-12`, `TSR-LOAD-12`. A pathless layout (`_authed`), not a route
group, wraps every protected route. `beforeLoad` throws the redirect before
any child loader runs, keeps the destination in `search.redirect`, and returns
only what it adds to the context. It has no side effect, since it also runs on
hover preload. The API still refuses the request on its own: the guard is the
screen's, not the data's.

`src/routes/_authed.tsx`:

```tsx
import { createFileRoute, Outlet, redirect } from '@tanstack/react-router'

export const Route = createFileRoute('/_authed')({
  beforeLoad: ({ context, location }) => {
    if (!context.auth.user) {
      throw redirect({ to: '/login', search: { redirect: location.href } })
    }
    return { user: context.auth.user }
  },
  component: Outlet,
})
```

## 4. Login and the post-login destination

Rules: `TSR-SEARCH-03`, `TSR-SEARCH-04`, `TSR-SEARCH-16`, `TSR-NAV-09`. The
destination is validated as an internal path and falls back to `/invoices`
when it is missing or refused. The navigation after sign-in replaces the login
entry, and runs once the new user has reached the router context.

`src/routes/login.tsx`:

```tsx
import { createFileRoute, useNavigate } from '@tanstack/react-router'
import { useEffect } from 'react'
import { z } from 'zod'
import { useAuth } from '../auth'

const internalPath = z
  .string()
  .refine((path) => path.startsWith('/') && !path.startsWith('//'), 'external destination')
  .catch('/invoices')

export const Route = createFileRoute('/login')({
  validateSearch: z.object({ redirect: internalPath.default('/invoices') }),
  component: Login,
})

function Login() {
  const { redirect: destination } = Route.useSearch()
  const auth = useAuth()
  const navigate = useNavigate()

  useEffect(() => {
    if (auth.user) void navigate({ href: destination, replace: true })
  }, [auth.user, destination, navigate])

  return (
    <button type="button" onClick={() => auth.signIn({ id: crypto.randomUUID(), name: 'Ada' })}>
      Sign in
    </button>
  )
}
```

## 5. A list: layout, search params and the loader

Rules: `TSR-ROUTE-04`, `TSR-ROUTE-09`, `TSR-LOAD-11`, `TSR-SEARCH-01`,
`TSR-SEARCH-03`, `TSR-SEARCH-04`, `TSR-SEARCH-07`, `TSR-SEARCH-11`,
`TSR-SEARCH-12`, `TSR-LOAD-03`, `TSR-LOAD-04`, `TSR-LOAD-15`, `TSR-LOAD-16`,
`TSR-NAV-04`. The layout renders `<Outlet />` and holds the not-found screen
for its children; the list is its index route. Each search key falls back on a
missing (`.default`) and on a malformed value (`.catch`), and
`stripSearchParams` names the same defaults. `loaderDeps` returns only the two
keys the loader reads; the loader and the component use the same
`invoiceListOptions`, and the loader warms the cache with `ensureQueryData`.
The next page keeps the other keys with the function form.

`src/routes/_authed/invoices/route.tsx`:

```tsx
import { createFileRoute, Outlet } from '@tanstack/react-router'

export const Route = createFileRoute('/_authed/invoices')({
  component: () => (
    <main>
      <h1>Invoices</h1>
      <Outlet />
    </main>
  ),
  notFoundComponent: () => <p>This invoice does not exist.</p>,
})
```

`src/routes/_authed/invoices/index.tsx`:

```tsx
import { useSuspenseQuery } from '@tanstack/react-query'
import { createFileRoute, Link, stripSearchParams } from '@tanstack/react-router'
import { z } from 'zod'
import { invoiceStatuses } from '../../../invoices/invoice'
import { invoiceListOptions } from '../../../invoices/invoices.queries'
import { InvoiceFilters } from './-components/invoice-filters'

const defaults = { page: 1, status: 'all' } as const

const invoiceSearch = z.object({
  page: z.int().min(1).default(defaults.page).catch(defaults.page),
  status: z.enum(invoiceStatuses).default(defaults.status).catch(defaults.status),
})

export const Route = createFileRoute('/_authed/invoices/')({
  validateSearch: invoiceSearch,
  search: { middlewares: [stripSearchParams(defaults)] },
  loaderDeps: ({ search: { page, status } }) => ({ page, status }),
  loader: ({ context, deps }) => context.queryClient.ensureQueryData(invoiceListOptions(deps)),
  errorComponent: () => <p role="alert">The invoices could not be loaded.</p>,
  component: InvoicesPage,
})

function InvoicesPage() {
  const search = Route.useSearch()
  const { data } = useSuspenseQuery(invoiceListOptions(search))

  return (
    <>
      <InvoiceFilters />
      <ul>
        {data.items.map((invoice) => (
          <li key={invoice.id}>
            <Link to="/invoices/$invoiceId" params={{ invoiceId: invoice.id }}>
              {invoice.customer}
            </Link>
          </li>
        ))}
      </ul>
      {data.hasMore && (
        <Link from={Route.fullPath} search={(prev) => ({ ...prev, page: prev.page + 1 })}>
          Next page
        </Link>
      )}
    </>
  )
}
```

## 6. A component outside the route file

Rules: `TSR-LOAD-07`, `TSR-NAV-03`, `TSR-NAV-04`, `TSR-ROUTE-13`,
`TSR-SEARCH-07`. The helper folder starts with `-`, so it is not a route. The
component reads search through `getRouteApi` with the route id, never by
importing `Route`; its relative links name `from` once, as a constant. The
route id keeps the pathless segment (`/_authed/invoices/`); `from` is the path
(`/invoices/`).

`src/routes/_authed/invoices/-components/invoice-filters.tsx`:

```tsx
import { getRouteApi, Link } from '@tanstack/react-router'
import { invoiceStatuses } from '../../../../invoices/invoice'

const ROUTE_ID = '/_authed/invoices/' as const
const ROUTE_PATH = '/invoices/' as const
const route = getRouteApi(ROUTE_ID)

export function InvoiceFilters() {
  const current = route.useSearch({ select: (search) => search.status })

  return (
    <nav aria-label="Status">
      {invoiceStatuses.map((status) => (
        <Link
          key={status}
          from={ROUTE_PATH}
          to="."
          search={(prev) => ({ ...prev, status, page: 1 })}
          aria-current={status === current ? 'page' : undefined}
        >
          {status}
        </Link>
      ))}
    </nav>
  )
}
```

## 7. A detail: not found and retry

Rules: `TSR-LOAD-10`, `TSR-LOAD-11`, `TSR-LOAD-15`, `TSR-LOAD-16`, `TSR-NAV-01`.
A missing invoice throws `notFound()`, shown by the layout's
`notFoundComponent` (§ 5), since a leaf renders no `<Outlet />`. The retry
button re-runs the loader with `router.invalidate()`. Links to this route pass
the id in `params`, never in an interpolated `to` (§ 5).

`src/routes/_authed/invoices/$invoiceId.tsx`:

```tsx
import { useSuspenseQuery } from '@tanstack/react-query'
import { createFileRoute, notFound, useRouter } from '@tanstack/react-router'
import { invoiceOptions } from '../../../invoices/invoices.queries'

export const Route = createFileRoute('/_authed/invoices/$invoiceId')({
  loader: async ({ context, params }) => {
    const invoice = await context.queryClient.ensureQueryData(invoiceOptions(params.invoiceId))
    if (!invoice) throw notFound()
  },
  errorComponent: InvoiceError,
  component: InvoicePage,
})

function InvoicePage() {
  const { invoiceId } = Route.useParams()
  const { data: invoice } = useSuspenseQuery(invoiceOptions(invoiceId))
  if (!invoice) return null
  return (
    <article>
      <h2>{invoice.customer}</h2>
      <p>{invoice.amount}</p>
    </article>
  )
}

function InvoiceError() {
  const router = useRouter()
  return (
    <p role="alert">
      The invoice could not be loaded.{' '}
      <button type="button" onClick={() => void router.invalidate()}>
        Try again
      </button>
    </p>
  )
}
```

## 8. A form that blocks leaving

Rules: `TSR-NAV-15`, `TSR-NAV-09`, `TSR-NAV-02`. A form with unsaved text blocks
in-app navigation and closing the tab. After the save the form navigates to
the new invoice, replacing the form's entry and passing the blocker; the
destination exists only after the mutation, so this is `navigate()`, not a
`<Link>`.

`src/routes/_authed/invoices/new.tsx`:

```tsx
import { createFileRoute, useBlocker, useNavigate } from '@tanstack/react-router'
import { useState } from 'react'
import { useCreateInvoice } from '../../../invoices/invoices.mutations'

export const Route = createFileRoute('/_authed/invoices/new')({
  component: NewInvoicePage,
})

function NewInvoicePage() {
  const [customer, setCustomer] = useState('')
  const create = useCreateInvoice()
  const navigate = useNavigate({ from: Route.fullPath })
  const dirty = customer !== '' && !create.isSuccess

  useBlocker({
    shouldBlockFn: () => dirty && !window.confirm('Discard the new invoice?'),
    enableBeforeUnload: () => dirty,
  })

  return (
    <form
      onSubmit={(event) => {
        event.preventDefault()
        create.mutate(
          { customer, amount: 1500 },
          {
            onSuccess: (created) =>
              navigate({
                to: '/invoices/$invoiceId',
                params: { invoiceId: created.id },
                replace: true,
                ignoreBlocker: true,
              }),
          },
        )
      }}
    >
      <input value={customer} onChange={(event) => setCustomer(event.target.value)} />
      <button type="submit" disabled={create.isPending}>
        Save
      </button>
    </form>
  )
}
```

## 9. Tests with no browser

Rules: `TSR-LOAD-06`, `TSR-SEARCH-03`, `TSR-SEARCH-16`, `TSR-LOAD-11`. Each test
builds the router on a memory history with its own `QueryClient` and auth
state, and `router.load()` runs matching, guards and loaders without
rendering. Under `bun test` there is no `window`, so the router needs
`isServer: false` and an `origin`; without them `load()` matches nothing.
The tests check that a signed-out visit is redirected before any request, a
malformed page falls back, an external destination is refused, and a missing
invoice reaches the parent's not-found screen.

`src/router.test.ts`:

```ts
import { afterEach, expect, mock, test } from 'bun:test'
import { QueryClient } from '@tanstack/react-query'
import { createMemoryHistory, createRouter } from '@tanstack/react-router'
import type { User } from './auth'
import { routeTree } from './routeTree.gen'

const realFetch = globalThis.fetch
afterEach(() => {
  globalThis.fetch = realFetch
})

function serve(handler: (url: string) => Response) {
  const fetchMock = mock(async (input: string | URL | Request) => handler(String(input)))
  globalThis.fetch = fetchMock as unknown as typeof fetch
  return fetchMock
}

async function open(path: string, user: User | null) {
  const router = createRouter({
    routeTree,
    isServer: false,
    origin: 'http://localhost',
    history: createMemoryHistory({ initialEntries: [path] }),
    context: {
      queryClient: new QueryClient({ defaultOptions: { queries: { retry: false } } }),
      auth: { user, signIn: () => {}, signOut: () => {} },
    },
  })
  await router.load()
  return router
}

const ada: User = { id: crypto.randomUUID(), name: 'Ada' }
const emptyPage = () => Response.json({ items: [], total: 0, hasMore: false })

test('a signed-out visit is redirected before the loader runs', async () => {
  const fetchMock = serve(emptyPage)
  const router = await open('/invoices?status=%22open%22', null)
  expect(router.state.location.pathname).toBe('/login')
  expect(router.state.location.search).toEqual({ redirect: '/invoices?status=open' })
  expect(fetchMock).not.toHaveBeenCalled()
})

test('a malformed page falls back to the first page', async () => {
  const fetchMock = serve(emptyPage)
  const router = await open('/invoices?page=banana', ada)
  const match = router.state.matches.find((m) => m.routeId === '/_authed/invoices/')
  expect(match?.search).toMatchObject({ page: 1, status: 'all' })
  expect(String(fetchMock.mock.calls[0]?.[0])).toBe('/api/invoices?page=1&status=all')
})

test('an external post-login destination falls back to an internal one', async () => {
  for (const destination of ['https://evil.example/phish', '//evil.example']) {
    const router = await open(`/login?redirect=${encodeURIComponent(destination)}`, null)
    const login = router.state.matches.find((m) => m.routeId === '/login')
    expect(login?.search).toEqual({ redirect: '/invoices' })
  }
})

test('a missing invoice renders the not-found screen of its parent', async () => {
  serve(() => Response.json({ title: 'not found' }, { status: 404 }))
  const router = await open(`/invoices/${crypto.randomUUID()}`, ada)
  const parent = router.state.matches.find((m) => m.routeId === '/_authed/invoices')
  expect(parent?.status).toBe('notFound')
})
```
