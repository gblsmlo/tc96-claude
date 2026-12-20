---
name: tanstack-query
description: 'Writes or fixes TanStack Query v5 code in React (query keys and queryOptions, queryFn, staleTime and gcTime, useMutation, invalidation, setQueryData, optimistic updates, pagination, infinite queries, prefetch, select, useSuspenseQuery, SSR hydration, network mode), against the TSQ-* rules it holds and the SCH-* rules. Use whenever a change or bug is about remote data on the client, even if TanStack Query is not named: a screen that does not update after a save, one item showing another item''s data, a spinner that never leaves, every tab focus refetching everything, an error body cached as success, a "Next" button that skips a page, a rollback that restores the wrong value, one user seeing another user''s data after SSR. Not for routes, loaders or search params (tanstack-router), a review or audit (tanstack-review), or the Eden call inside the queryFn (elysia).'
version: 1.0.0
defines: [TSQ-BASE, TSQ-CACHE, TSQ-MUT, TSQ-PATTERN, TSQ-SSR]
rules:
  - SCH@^1
  - TSR-LOAD@^1
  - ELYSIA-TYPE@^2
---

# tanstack-query

Write or fix server-state code with TanStack Query v5. The rules are below;
the API comes from
[tanstack.com/query](https://tanstack.com/query/latest/docs/framework/react/overview);
the setup and the version line are in
[TanStack Query](../../docs/stack/typescript/tanstack-query.md) §§ 3 and 4.
The code that applies the rules is in [examples](references/examples.md).

## Stops and hand-overs

| Case | Do |
| --- | --- |
| `@tanstack/react-query` below 5, or a v6 pre-release | Stop: the rules are for v5. Ask before upgrading. |
| Review, audit, "why does this not update" with no change asked | The skill `tanstack-review`. |
| A route's `loader`, `beforeLoad`, search params or `router.invalidate()` | The skill `tanstack-router`; the `queryOptions` the loader shares stay here. |
| The Eden call inside a `queryFn` or `mutationFn` | The skill `elysia` (`ELYSIA-TYPE-08` to `-10`, `-16`); the query around it stays here. |
| The response schema itself | The skill `zod`; the `parse` call in the `queryFn` stays here. |
| Data that never comes from a server, or a value that belongs in the URL | Not Query: `useState`, or a search param (`tanstack-router`). |
| A package to install or a version to change | Ask first. |

## Steps

1. **Version and project rules.** Read the installed version
   (`bun pm ls @tanstack/react-query`, else the lockfile) and, for mutation
   callbacks, the installed `.d.ts` (`context.client` does not exist on every
   v5). A project file with `defines:` for a `TSQ-*` prefix
   (`grep -rlE "^defines:.*TSQ-" docs`) wins over this skill; say so under
   `Open`.
2. **Scope.** The query or mutation asked for, the `queryOptions` it uses,
   every component and loader that reads the same key, and their tests. List
   the keys the change reads and writes, and the mutations that write them.
3. **Decide before writing.**
   - Freshness: `staleTime` by how often the data changes, not by the screen
     (`TSQ-CACHE-01`); `'static'` only for data nothing writes
     (`TSQ-CACHE-02`).
   - After a write: invalidate the narrowest prefix (default), write the
     returned resource with `setQueryData`, or update optimistically when the
     delay is felt in the interaction (`TSQ-MUT-07` to `-11`).
   - Shape: one request, then parallel, then serial with prefetch; a
     dependent query states why (`TSQ-PATTERN-01`).
4. **Apply the rules below.** Open the section of
   [examples](references/examples.md) that matches the change (client, keys,
   list, detail, mutation, infinite, Suspense, SSR, tests) and follow its
   shape. A departure the project requires goes under `Open` with its reason.
5. **Tests.** Each query has a test where the server fails (the error state,
   not success with the error body) and, when the key has a variable, two
   values that do not share data. Each mutation has a test that the screen
   shows the new value after it settles, and, when optimistic, that a failure
   restores the previous value.
6. **Prove it.**

   | Check | Passes when |
   | --- | --- |
   | the changed test files, one by one (`bun test ./<path>.test.ts`, or the project's runner) | exit 0 |
   | `scripts.typecheck`, else `bunx tsc --noEmit` | exit 0 |
   | `scripts.lint`, when `@tanstack/eslint-plugin-query` is configured | exit 0 |

   Cannot run: `Not run`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails
silently, only with real data or only under load), the rule, and why. The IDs
missing from a series were removed in 2.0.0; each is listed in
[TanStack Query](../../docs/stack/typescript/tanstack-query.md) § 7.

### Client, keys and query functions (`TSQ-BASE-*`)

- **`TSQ-BASE-01`** trap. Never construct the `QueryClient` in a render body: module scope, or `useState(() => new QueryClient())` when the app can remount. Why: a new client per render drops the whole cache and refetches everything.
- **`TSQ-BASE-02`** decision. A key is `[entity, scope, { params }]` (`['todos', 'list', { page, status }]`): parameters go in one object, never in loose array positions. Why: array order is part of the hash and object key order is not, and prefix invalidation needs a stable hierarchy.
- **`TSQ-BASE-03`** trap. Every variable the `queryFn` reads is in the `queryKey`. Why: without it two values share one cache entry and item B shows item A's data.
- **`TSQ-BASE-04`** trap. A `queryFn` never resolves `undefined`; for "nothing found" it resolves `null`. Why: `undefined` marks the query failed.
- **`TSQ-BASE-05`** trap. A `fetch`-based `queryFn` checks `response.ok` and throws. Why: `fetch` resolves on 404 and 500, so the error body is cached as success.
- **`TSQ-BASE-06`** decision. `SCH-*` at the client boundary: the `queryFn` returns the result of a schema parse, never raw JSON. Why: a changed API contract otherwise arrives as `status: 'success'` with the wrong shape.
- **`TSQ-BASE-07`** trap. A first-load spinner on a query that can be disabled uses `isLoading`, never `isPending`. Why: a disabled query stays `pending` + `idle`, so the spinner never leaves.
- **`TSQ-BASE-08`** trap. In `networkMode: 'online'` the loading screen also handles `fetchStatus === 'paused'`. Why: offline, a first load is `pending` + `paused` and looks like endless loading.
- **`TSQ-BASE-09`** decision. A query read in more than one place (two components, a component and a loader, a prefetch) is an exported `queryOptions` that holds its key and its `queryFn` together; never rebuilt at each site.
- **`TSQ-BASE-10`** decision. `@tanstack/react-query` is pinned to an exact version. Why: type changes ship as patch releases.

### Freshness and cache (`TSQ-CACHE-*`)

- **`TSQ-CACHE-01`** decision. `staleTime` is set explicitly, on the query or in `defaultOptions`; keeping `0` is a choice written down, not an omission.
- **`TSQ-CACHE-02`** trap. `staleTime: 'static'` never goes on data any mutation can change; use `Infinity` for "never stale". Why: `'static'` also ignores `invalidateQueries`, which then runs without an error and changes nothing.
- **`TSQ-CACHE-03`** decision. Over-fetching is fixed with `staleTime` first; `refetchOnWindowFocus`, `refetchOnMount` or `refetchOnReconnect: false` only as fine-tuning after it. Why: turning one trigger off leaves the others on the opposite policy in the same cache.
- **`TSQ-CACHE-04`** trap. A `queryFn` returns JSON-compatible data; convert to `Date`, `Map`, `Set` or a class in `select` or in the component. Why: such values always look new, which turns structural sharing off and re-renders every consumer on each refetch.
- **`TSQ-CACHE-05`** trap. Never destructure a query result with a rest element (`const { data, ...rest }`). Why: it reads every property, so the component re-renders on each `isFetching` change.
- **`TSQ-CACHE-06`** trap. `initialData` is never partial or skeleton data; provisional data is `placeholderData`. Why: `initialData` is written to the cache and served to every reader of the key.
- **`TSQ-CACHE-07`** trap. `initialData` taken from another cache entry comes with `initialDataUpdatedAt`. Why: without it old data counts as just fetched and `staleTime` shields it from refetch.
- **`TSQ-CACHE-08`** trap. Nothing acts on placeholder data: a submit, a "next page" control or a decision based on `data` is disabled while `isPlaceholderData` is true. Why: the data is the previous page or a skeleton, so a fast click skips a page or submits wrong values.

### Mutations and invalidation (`TSQ-MUT-*`)

- **`TSQ-MUT-01`** trap. A server write uses `useMutation`; `useQuery` never sends POST, PUT, PATCH or DELETE. Why: a query reruns on mount, focus, reconnect and retry, repeating the write.
- **`TSQ-MUT-02`** trap. A callback that invalidates or refetches returns the Promise (`onSuccess: () => queryClient.invalidateQueries(...)`). Why: otherwise the mutation leaves `pending` before the list updates and the user clicks again.
- **`TSQ-MUT-03`** trap. Cache sync, invalidation and rollback go in the `useMutation` callbacks, never in the ones passed to `mutate(vars, {...})`; navigation, toasts and closing a modal go in `mutate`'s. Why: `mutate`'s callbacks do not run if the component unmounts first.
- **`TSQ-MUT-04`** trap. `await mutateAsync(...)` sits in `try/catch`, or the caller uses `mutate`. Why: `mutateAsync` rejects even when `onError` exists, as an unhandled rejection.
- **`TSQ-MUT-05`** trap. `retry` on a mutation stays off unless the server makes the write idempotent. Why: a retried POST creates the order twice.
- **`TSQ-MUT-06`** trap. Mutations that write the same cache entry share `scope: { id }`. Why: in parallel they reach the server in any order, and nested optimistic snapshots roll back to the wrong value.
- **`TSQ-MUT-07`** decision. Invalidate the narrowest key prefix that covers what the write changed; `invalidateQueries()` with no filter never enters new code.
- **`TSQ-MUT-08`** trap. `setQueryData` writes a new object; never mutate the one read from the cache. Why: the cache changes and the screen does not.
- **`TSQ-MUT-09`** trap. A `setQueryData` updater returns `undefined` when it receives `undefined` (`(old) => old?.map(...)`). Why: otherwise a write creates a cache entry that was never fetched, and partial data is served as complete.
- **`TSQ-MUT-10`** trap. An optimistic update on the cache has the whole cycle: `await cancelQueries` → snapshot → `setQueryData` → restore the snapshot in `onError` → invalidate in `onSettled` (returned, `TSQ-MUT-02`). Why: an in-flight refetch otherwise overwrites the optimism, and invalidating only on success leaves a rolled-back value unchecked against the server.
- **`TSQ-MUT-11`** trap. The snapshot travels in the `onMutate` return (the third callback argument, named `onMutateResult`), and `onError` checks it exists before restoring; never a `useRef`, module variable or component state. Why: concurrent mutations overwrite a shared snapshot, and if `onMutate` threw, the rollback line is the one that crashes.

### Query patterns (`TSQ-PATTERN-*`)

- **`TSQ-PATTERN-01`** decision. A query chained with `enabled` on another's result states, in a comment or an ADR, why the API cannot return both in one call. Why: each link adds a full round trip.
- **`TSQ-PATTERN-04`** decision. A paginated query has the page in its key and `placeholderData: keepPreviousData`. Why: each page is a new key, so without it the table empties on every page change.
- **`TSQ-PATTERN-07`** trap. `fetchNextPage` is never called while `isFetchingNextPage` is true (guard the `IntersectionObserver`). Why: an infinite query has one fetch in flight, and a second call overwrites the refresh in progress.
- **`TSQ-PATTERN-08`** decision. An infinite query with no natural end declares `maxPages`, with `getPreviousPageParam` when the user can scroll back. Why: a refetch reloads every stored page in series.
- **`TSQ-PATTERN-10`** trap. A disabled query (`enabled: false`) never holds data a mutation must keep fresh. Why: it ignores `invalidateQueries` and `refetchQueries`.
- **`TSQ-PATTERN-11`** trap. Data a screen needs is never obtained with `prefetchQuery`: outside a loader use `fetchQuery`; inside a route loader, `ensureQueryData` (`TSR-LOAD-16`). Where the installed version deprecates them, `queryClient.query()` with the same meaning. Why: `prefetchQuery` returns nothing and never throws.
- **`TSQ-PATTERN-13`** trap. `select` never validates or throws; validation is in the `queryFn` (`TSQ-BASE-06`). Why: an error in `select` gives `isSuccess: true` with `data: undefined`.
- **`TSQ-PATTERN-14`** trap. An expensive `select` is a stable function (defined outside the component, or `useCallback`). Why: an inline `select` runs again on every render.

### Suspense, SSR, cancellation and network (`TSQ-SSR-*`)

- **`TSQ-SSR-02`** trap. Independent suspense queries are not read one after another in one component: use `useSuspenseQueries`, or sibling components with their own boundaries. Why: the first suspends before the second starts, so two 300 ms reads take 600 ms.
- **`TSQ-SSR-03`** trap. An Error Boundary that offers "try again" over queries is wrapped by `QueryErrorResetBoundary` or calls `useQueryErrorResetBoundary`'s `reset`. Why: otherwise the query keeps its error and the boundary fires again at once.
- **`TSQ-SSR-04`** trap. On the server, a `QueryClient` is created per request, never in module scope. Why: a shared cache serves one user's data to another.
- **`TSQ-SSR-05`** trap. An SSR app sets `staleTime` above `0` on the client. Why: with `0` the client refetches everything the server just rendered.
- **`TSQ-SSR-06`** trap. Never `gcTime: 0` in an app with hydration. Why: the docs tie it to hydration errors.
- **`TSQ-SSR-07`** decision. Server data reaches the client as `dehydrate()` consumed by `<HydrationBoundary>`, not as `initialData` passed down the tree. Why: `initialData` never overwrites the cache, even with fresher data.
- **`TSQ-SSR-08`** trap. A Server Action or server function is never a `queryFn`; reads go through an HTTP route. Why: Server Actions run one at a time, which rebuilds the waterfall.
- **`TSQ-SSR-09`** decision. `@tanstack/react-query-next-experimental` enters production only with a recorded decision: the docs mark it experimental.
- **`TSQ-SSR-10`** trap. A `queryFn` that does cancellable I/O passes the `signal` it receives to `fetch` or the HTTP client. Why: otherwise abandoned requests stay in flight, N at a time in a type-ahead search.
- **`TSQ-SSR-11`** trap. A `queryFn` that needs no network (local storage, IndexedDB, memory) declares `networkMode: 'always'`. Why: in the default `online` mode it never runs offline.

## Report

```text
tanstack-query write: <scope>: <n> files; @tanstack/react-query <version>
Keys: <key> — read by <files>; written by <mutations>; staleTime <value>
Changed: <file:line> — <what> (<ID>)
Checks: <command> → <result>; Not run: <check, why>
Open: <questions; project rules that differ; files for tanstack-router, elysia or zod>
```
