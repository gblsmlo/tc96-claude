---
description: "Templates of the routing layer of a TanStack Start feature: the router, the route pages and search, the guard, one folder per route, and the barrel."
---

# Templates: routes

The URL side of a feature. Placeholders and shapes are in [templates.md](templates.md).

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


## `route/` — the route pages, the search (L, D, G)

The route page reads the URL and the cache the loader filled, with the same options object, and hands the page plain props:

```tsx
// features/invoices/route/invoices-route-page.tsx
import { useSuspenseQuery } from '@tanstack/react-query'
import { getRouteApi } from '@tanstack/react-router'
import { unwrap } from '../../error'
import { invoicesQueries } from '../lib/invoices-queries'
import { InvoicesPage } from '../pages/invoices-page'

const route = getRouteApi('/_authed/invoices/')

export function InvoicesRoutePage() {
  const search = route.useSearch()
  const { data } = useSuspenseQuery({ ...invoicesQueries.list(search), select: unwrap })
  return <InvoicesPage page={data} search={search} />
}
```

```tsx
// features/invoices/route/invoice-route-page.tsx
import { useSuspenseQuery } from '@tanstack/react-query'
import { getRouteApi } from '@tanstack/react-router'
import { unwrap } from '../../error'
import { parseInvoiceId } from '../lib/invoice-id'
import { invoicesQueries } from '../lib/invoices-queries'
import { InvoiceSinglePage } from '../pages/invoice-single-page'

const route = getRouteApi('/_authed/invoices/$id')

/** The loader already refused a bad id and a missing invoice (`notFound()`): here the id parses. */
export function InvoiceRoutePage() {
  const id = parseInvoiceId(route.useParams().id) as number
  const { data } = useSuspenseQuery({ ...invoicesQueries.detail(id), select: unwrap })
  return <InvoiceSinglePage invoice={data} />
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
export const Route = createFileRoute('/_authed')({ beforeLoad: authedGuard, component: AuthedLayout })
```

A session that could not be read throws from the guard and reaches the router's `AppErrorPage`; a session without a workspace throws `throwAppError({ kind: 'forbidden', reason })` and reaches the same page; only the missing session and the onboarding redirect ([errors.md](errors.md#the-use-cases-and-their-one-treatment)). A redirect-only route (the admin's home) gets a guard of its own (`homeGuard` over `leaveForHome`), never a decision written in the route file. The session is never a query: a guard reads it on each navigation, so a sign-out in another tab counts on the next one.


## Routes — one folder per route (L, D)

The folder sits under the repository's private layout (`routes/_authed/` in tc96-mono; another parent, such as a workspace segment, when the repository has one). The loader awaits the query into the cache and returns nothing: the cache owns the data, and the route page reads it.

```tsx
// routes/_authed/invoices/index.tsx
import { createFileRoute } from '@tanstack/react-router'
import { unwrap } from '../../../features/error'
import { InvoicesRoutePage, invoicesQueries, invoicesRouteData, invoicesSearch } from '../../../features/invoices'

export const Route = createFileRoute('/_authed/invoices/')({
  staticData: { layout: 'collection', title: 'Faturas', access: invoicesRouteData.access },
  validateSearch: invoicesSearch,
  loaderDeps: ({ search }) => search,
  loader: async ({ context, deps }) => {
    unwrap(await context.queryClient.query(invoicesQueries.list(deps)))
  },
  component: InvoicesRoutePage,
})
```

```tsx
// routes/_authed/invoices/$id.tsx
import { createFileRoute, notFound } from '@tanstack/react-router'
import { unwrap } from '../../../features/error'
import { InvoiceRoutePage, invoicesQueries, invoicesRouteData, parseInvoiceId } from '../../../features/invoices'

export const Route = createFileRoute('/_authed/invoices/$id')({
  staticData: { title: 'Fatura', ...invoicesRouteData },
  loader: async ({ context, params }) => {
    const id = parseInvoiceId(params.id)
    if (id === null) throw notFound()
    unwrap(await context.queryClient.query(invoicesQueries.detail(id)))
  },
  component: InvoiceRoutePage,
})
```

No route declares `errorComponent` or `notFoundComponent`: the router's defaults of `features/error` show every failure ([errors.md](errors.md)). An area by role adds its guard before any loader: `beforeLoad: ({ context }) => requirePermission(canManageInvoices(context.role))`.

```ts
// features/invoices/config/route-data.ts — the words the error pages read from staticData
export const invoicesRouteData = { access: invoicesVocabulary.forbidden, record: invoicesVocabulary.invoice.entity }
```

When the app declares its routes in `src/routes.ts` (`@tanstack/virtual-file-routes`), each file is added there; the URL may be in the product's language, the folder keeps the capability's name:

```ts
// src/routes.ts, inside the private layout
  route('/faturas', [index('_authed/invoices/index.tsx'), route('/$id', '_authed/invoices/$id.tsx')]),
```

Never `invoices.index.tsx` or `invoices.$id.tsx`; never a sibling `invoices.tsx` layout (a shared layout is `invoices/route.tsx` with `<Outlet />`). Run `bun run build` in the app to regenerate `routeTree.gen.ts`.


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
