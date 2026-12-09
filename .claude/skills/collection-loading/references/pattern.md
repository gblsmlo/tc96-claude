# The pattern

The code below is the tasks route of lemind after PR #597, renamed to `<c>` (`tasks`), `<C>` (`Tasks`) and `<route>` (`tarefas`). Copy it, then adjust the reads and props to the route at hand.

## Contents

- [The shared helpers](#the-shared-helpers)
- [The prefetch](#the-prefetch)
- [The route file](#the-route-file)
- [The route page](#the-route-page)
- [The page of a state](#the-page-of-a-state)
- [The screen and the block](#the-screen-and-the-block)
- [Refusals](#refusals)
- [What the tests pin](#what-the-tests-pin)
- [Pitfalls](#pitfalls)
- [Brief](#brief)

## The shared helpers

`apps/admin/src/features/core/query/use-collection-query.ts`, created once per repository:

```ts
import {
  type FetchQueryOptions,
  keepPreviousData,
  type QueryClient,
  type QueryKey,
  useQuery,
  type UseQueryOptions,
} from '@tanstack/react-query'

export const NO_ITEMS: never[] = []

export const EMPTY_PAGE = { items: NO_ITEMS, total: 0, hasMore: false }

export const prefetchQuery = <TQueryFnData, TData, TKey extends QueryKey>(
  client: QueryClient,
  options: FetchQueryOptions<TQueryFnData, Error, TData, TKey>,
) => client.prefetchQuery(options)

// The server renders once, so the HTML only matches the client's first render when the reads ended.
export const awaitOnServer = (reads: readonly Promise<void>[]) =>
  typeof document === 'undefined' ? Promise.all(reads).then(() => undefined) : undefined

const throwWhenNoData = (_error: Error, query: { state: { data: unknown } }) => query.state.data === undefined

export function useCollectionQuery<TData, TKey extends QueryKey>(options: UseQueryOptions<TData, Error, TData, TKey>) {
  const { data, isPending, isPlaceholderData } = useQuery({
    ...options,
    placeholderData: keepPreviousData,
    retry: false,
    throwOnError: throwWhenNoData,
  })
  return { data, loading: isPending || isPlaceholderData }
}

export interface CatalogsLoading {
  assignees?: boolean
  savedViews?: boolean
  tags?: boolean
}

export function useCatalogQuery<TData, TKey extends QueryKey>(
  options: UseQueryOptions<TData, Error, TData, TKey>,
  fallback: TData,
): { data: TData; loading: boolean } {
  const { data, isPending } = useQuery({ ...options, retry: false, throwOnError: throwWhenNoData })
  return { data: data ?? fallback, loading: isPending }
}
```

- **`loading`** is `isPending || isPlaceholderData`. It is true on the first read, when no data exists yet, and on a reload, while the previous key's data is shown.
- **`throwOnError: throwWhenNoData`** sends a failed first read to the router's error page. A failed reload keeps the rows on screen.
- **`retry: false`** keeps a failure from holding the skeleton for three retries. The api's errors are answers, not flakes.

## The prefetch

`features/<c>/lib/prefetch-<c>-page.ts`, re-exported by `route/<c>-route.ts`:

```ts
import type { QueryClient } from '@tanstack/react-query'
import { savedViewsQuery, tagsQuery, taskAssigneesQuery } from '../../core/query/collection-queries'
import { awaitOnServer, prefetchQuery } from '../../core/query/use-collection-query'
import type { <c>PageDeps } from './<c>-page-deps'
import { <c>Queries } from './<c>-queries'

export type <C>PageDeps = ReturnType<typeof <c>PageDeps>

/** Everything the list page reads, started by the route's loader so the server renders it whole. */
export const prefetch<C>Page = (queryClient: QueryClient, deps: <C>PageDeps) =>
  awaitOnServer([
    prefetchQuery(queryClient, <c>Queries.list(deps)),
    prefetchQuery(queryClient, taskAssigneesQuery),
    prefetchQuery(queryClient, tagsQuery),
    prefetchQuery(queryClient, savedViewsQuery('<c>')),
  ])
```

Every read the old loader awaited goes here, with the same query options the route page reads. A read the loader did not start comes up as a waterfall after the first render.

## The route file

```tsx
export const Route = createFileRoute('/_authed/_app/$slug/<route>/')({
  staticData: { layout: 'collection', title: vocabulary.navigation.<c>.label, access: <c>RouteData.access },
  head: () => ({ meta: [/* unchanged */] }),
  validateSearch: <c>Search,
  search: { middlewares: [stripSearchParams(<c>SearchDefaults)] },
  loaderDeps: ({ search }) => <c>PageDeps(search),
  loader: ({ context: { queryClient }, deps }) => {
    const rejectRefusedList = () => void rejectForbidden(queryClient.getQueryData(<c>Queries.list(deps).queryKey))
    rejectRefusedList()
    return prefetch<C>Page(queryClient, deps)?.then(rejectRefusedList)
  },
  component: <C>RoutePage,
})
```

- **No `async`.** In the browser the loader returns `undefined`, so the router mounts the route at once.
- **No `pendingComponent` and no `errorComponent`.** Failures go to the router's pages, under the error standard.

## The route page

```tsx
export function <C>RoutePage() {
  const navigate = useNavigate({ from: '/$slug/<route>/' })
  const search = useSearch({ from })
  const { data, loading } = useCollectionQuery(<c>Queries.list(useLoaderDeps({ from })))
  const assignees = useCatalogQuery(taskAssigneesQuery, NO_ITEMS)
  const tags = useCatalogQuery(tagsQuery, NO_ITEMS)
  const savedViews = useCatalogQuery(savedViewsQuery('<c>'), NO_ITEMS)
  const page = rejectForbidden(data ?? EMPTY_PAGE)
  return (
    <<C>Page
      assignees={assignees.data}
      catalogsLoading={{ assignees: assignees.loading, savedViews: savedViews.loading, tags: tags.loading }}
      loading={loading}
      onSearchChange={(changes) => void navigate({ search: (current) => ({ ...current, ...changes }) })}
      page={page}
      savedViews={savedViews.data}
      search={search}
      tags={tags.data}
    />
  )
}
```

- **The query options are the same objects the prefetch used**, so the route page reads the cache the loader filled.
- **Fallbacks are module constants** (`NO_ITEMS`, `EMPTY_PAGE`). A fresh `[]` on each render would change the props of every child on every render.

## The page of a state

```tsx
{!props.loading && page.total === 0 && !narrows<C>(search) ? <<C>EmptyPage /> : <PageMain><<C>Screen {...props} page={page} /></PageMain>}
```

While the list loads, `page` is `EMPTY_PAGE`. Without the `!props.loading` check, the empty page flashes on every first read.

## The screen and the block

The screen forwards `loading` as the block's `pending`, and each catalog flag the block accepts (`savedViewsLoading`, `membersLoading`…). With `pending` and no rows, the tc96 block draws `[data-slot="data-collection-skeleton"]`. With `pending` and rows, it wraps them in `[data-slot="data-collection-reloading"][aria-busy="true"]`: dimmed, bulk actions off, the toolbar kept.

Pass only the flags the block reads. A flag with no target in the block is dead code. Keep the shape (`catalogsLoading`) when a test or a sibling feature pins it.

## Refusals

Under the feature-scaffold error standard, the list answer may be a `Forbidden` value, and `rejectForbidden` throws it to the router's error page. That page uses `staticData.access`.

- **Not `select: rejectForbidden` on `useCollectionQuery`.** An error thrown in `select` puts the observer in error. `throwWhenNoData` then sees data (the refusal) and does not throw, so the page renders the refusal as an empty list.
- **Throw during render**, with `rejectForbidden(data ?? EMPTY_PAGE)` in the route page.
- **Throw in the loader** when the refusal is already cached (`getQueryData`), and on the server after the prefetch. The error-routes test ("a refused list is thrown as the same refusal") checks the loader.
- **Not `await` in the loader.** An awaiting loader makes the browser wait, which breaks the loader test "returns nothing to wait for in the browser".

## What the tests pin

These are lemind's names. Find the same tests in the target repository before you start, and run them on `main` first.

| Test | Pins |
| --- | --- |
| `collection-routes.test.ts` — "starts the list, the catalogs and the saved views, and returns before any of them ends" | The prefetch covers every read, and the loader does not await. |
| `collection-routes.test.ts` — "returns nothing to wait for in the browser" / "hands the router the reads to wait for" | `awaitOnServer` on each side. |
| `collection-routes.test.ts` — "declares no pending component" | No `pendingComponent`. |
| `<c>-collection-loading.test.tsx` — CLD-01 | Skeleton rows on the first read. |
| `<c>-collection-loading.test.tsx` — TASK-LOAD-02/04, CLD-11/12 | On reload the rows stay, busy and announced. |
| `<c>-collection-loading.test.tsx` — CLD-06 | Bulk actions disabled on reload. |
| `<c>-collection-loading.test.tsx` — CLD-17/22, `toolbar-catalog-loading.test.tsx` | The saved-views catalog shows its own loading state. |
| `<c>-empty-page.test.tsx` | No empty page while loading. |
| `error-routes.test.ts` | A refused list is thrown, from the loader too. |

## Pitfalls

- **A hover preloads the route** (`defaultPreload: 'intent'`). The navigation then measures a cached render, about 10 ms. This hides the old loader's wait from the baseline as well.
- **The home page may prefetch the collection.** Start the navigation from a page that does not read the target's queries.
- **The member's view preference is saved on the server.** A filter applied while testing becomes the next visit's default. Reset it after each run.
- **Enum values come from the contract.** A filter value the schema refuses (`done` for `completed`) silently opens the default list.
- **A stale `main`** brings the error standard back as a conflict in the route file and the route page. Merge, then resolve with [Refusals](#refusals).

## Brief

The builder's brief, filled from Step 0:

> Refactor the `<c>` collection route of `apps/admin` to the collection-loading pattern (skill `tc96:collection-loading`, `references/pattern.md`) inside the feature-scaffold layers. Files: `<the route file>`, `features/<c>/lib/prefetch-<c>-page.ts` (new), `route/<c>-route.ts`, `route/<c>-route-page.tsx`, `pages/<c>-page.tsx`, the screen and the collection view that mount `<Block>`. The block accepts `pending` and `<flags>`. Do not change any test file, do not edit `packages/ui/src/{blocks,patterns,helpers}`, and add no comment on a prop field. Gates: `<the loading and error test files>` file by file, where a test failing on main may keep failing, but by the same name; `bun fmt --check` and `bun lint` on the changed files. Do not run the typecheck; the orchestrator runs it alone. The folder `<temp folder>` belongs to the orchestrator: delete nothing in it.
