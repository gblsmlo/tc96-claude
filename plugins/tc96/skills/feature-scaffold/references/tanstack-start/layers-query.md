---
description: "Where TanStack Query enters a TanStack Start feature: the router's client, the loader, the query registry of a repository that has one."
docs:
  - https://tanstack.com/start/latest/docs/framework/react/guide/tanstack-query
---

# Where the query client enters

The rest of the layers are in [layers.md](layers.md).

Following TanStack Start's TanStack Query guide:

| Place | What it does |
| --- | --- |
| `src/router.tsx` | One `QueryClient` per router, created inside `getRouter` (never at module scope: Start makes a router per SSR request), with a freshness window (`defaultOptions.queries.staleTime`); `setupRouterSsrQueryIntegration` provides it and dehydrates the cache. The root route declares `queryClient` in `createRootRouteWithContext` |
| `lib/<c>-queries.ts` | The capability's reads: `<c>Queries.all` (the root key a mutation invalidates) and one `queryOptions` per read, its key carrying every value that changes the answer (the search, the id), its `queryFn` the server function |
| `lib/<c>-mutations.ts` | The capability's writes: one `mutationOptions` per write, with a `mutationKey`, its `mutationFn` the server function, and an `onSuccess` that returns `context.client.invalidateQueries({ queryKey: <c>Queries.all })` for a saved change (the mutation stays pending until the read is back) and nothing for an expected refusal |
| route file `loader` | `await context.queryClient.query(<c>Queries.…)` for what the page must render at once; `queryClient.query` replaces the deprecated `ensureQueryData` |
| route page | `useSuspenseQuery` with the same options object as the loader |
| component that writes | `useMutation(<c>Mutations.…)` and `mutateAsync` in its handler; a `redirect()` thrown by the server function is followed by `setupRouterSsrQueryIntegration` (`handleRedirects`, on by default), so the options call the server function directly |
| error page's retry | invalidate the feature's queries without refetch, then `router.invalidate()`: the loader would otherwise serve a fresh cached failure or 403 again |

`router.invalidate()` reloads what the router owns (loader data, route context); `invalidateQueries` reloads what the cache owns. Invalidate the owner of the data on screen, both only when a change touches both (a sign-in).

### A repository with a query registry

Some repositories keep a registry of query options in `features/core/query/` (for example `collection-queries.ts`, with its `STALE` presets and `prefetchQuery`/`awaitOnServer` helpers). The registry imports every feature, so it stays only for what several features read; the rest moves to the feature:

| Query | Where | Example |
| --- | --- | --- |
| a catalog several features read | the registry, imported from `features/core/query/` | `tagsQuery`, `savedViewsQuery`, `taskAssigneesQuery` (the members; twelve features read it) |
| a query with the feature's key, read by that feature | `lib/<c>-queries.ts` as `<c>Queries.<read>`, even when it joins other features' reads | `tasksQueries.list`, `tasksQueries.record` (the task, its documents, checklist, access and activity), `agendaQueries.window`, `inboxQueries.list`, `documentsQueries.library` |

Moving a query keeps its `queryKey`, `staleTime` and `refetchOnWindowFocus` exactly: other code invalidates by the key's prefix. `lib/<c>-queries.ts` imports the registry's helpers from their own files (`core/query/stale`, `core/query/simulate-latency`), never the registry: that import is the cycle the registry already has. Its options are functions or `queryOptions` objects whose `queryFn` reads the server function only when called, so importing another feature's barrel there evaluates nothing at load.

A test that replaces the feature's queries mocks `lib/<c>-queries` without importing the real module first: importing it loads the barrels it reads (documents, activity) before the test's other mocks are in place, and in one inbox page test that emptied every render.
