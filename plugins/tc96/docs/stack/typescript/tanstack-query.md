---
title: TanStack Query
kind: guide
description: "What TanStack Query is, what it owns in a project, how it is set up, which version the rules target and where its API and its rules are. Read before adding TanStack Query to a project or choosing where server state lives; the rules themselves are in the skill tanstack-query."
version: 2.0.0
origin: tc96-claude
local-changes: []
aliases:
  - "@tanstack/react-query"
  - React Query
docs: https://tanstack.com/query/latest/docs/framework/react/overview
mcp: none
---

# TanStack Query

## Contents

1. Definition
2. Responsibility
3. Version line
4. Setup
5. Where to look up the API
6. Where the rules are
7. Removed rules
8. Sources

## 1. Definition

TanStack Query is a server-state library. A query is a key, a function that
fetches, and a freshness policy; the `QueryClient` caches the result by key,
dedupes requests, refetches stale data in the background and shares one entry
between every component that reads the key. A mutation writes to the server
and decides which keys it made stale.

## 2. Responsibility

What TanStack Query owns in a project:

- Remote data on the client: its cache, its freshness (`staleTime`), its
  retention (`gcTime`) and its refetch triggers.
- Writes to the server (`useMutation`), the invalidation that follows them and
  optimistic updates of cached data.
- The loading and error states of remote data, and the Suspense and SSR
  hydration of that cache.

What TanStack Query does not own:

- The shape of the response and its validation: the schema, parsed in the
  `queryFn` ([Schema First](../../foundations/schema-first.md)).
- Ephemeral UI state (`useState`) and state that belongs in the URL (search
  params: [TanStack Router](tanstack-router.md)).
- The HTTP client that makes the call: `fetch`, or Eden for an Elysia API
  ([Eden](eden.md)).
- When a route loads its data: the router's `loader`, which only warms this
  cache ([TanStack Router](tanstack-router.md)).

## 3. Version line

The rules are written for TanStack Query v5 (checked on
`@tanstack/react-query` 5.104.5, 2026-08-14; npm `latest` was then 5.101.4).
v6 is a pre-release; write no code against it.

- Type changes ship as patch releases, so the exact version decides which
  signatures exist; the project pins it (`TSQ-BASE-10`).
- Mutation callbacks: the `onMutate` return is the third argument, named
  `onMutateResult`; a fourth argument `context` carries `client`. On a v5
  release older than that change `context` is `undefined`; read the installed
  types before using `context.client`.
- 5.104.5 marks `fetchQuery`, `ensureQueryData` and `prefetchQuery`
  `@deprecated` in favour of `queryClient.query()`; they still work, with the
  same semantics.
- `pending` queries can be dehydrated since v5.40.0, so streaming SSR does not
  await every prefetch.
- `gcTime` is the v4 `cacheTime`; `placeholderData: keepPreviousData` is the
  v4 `keepPreviousData: true`.

## 4. Setup

- `bun add @tanstack/react-query` at an exact version (`TSQ-BASE-10`); React
  18 or later.
- `@tanstack/react-query-devtools` in development; it is left out of
  production builds.
- `@tanstack/eslint-plugin-query`: it catches most missing query-key
  variables (`TSQ-BASE-03`).
- One `QueryClient` outside render, with `staleTime` chosen
  (`TSQ-BASE-01`, `TSQ-CACHE-01`); on the server, one per request
  (`TSQ-SSR-04`):

  ```tsx
  const queryClient = new QueryClient({
    defaultOptions: { queries: { staleTime: 60_000 } },
  })

  export function App() {
    return (
      <QueryClientProvider client={queryClient}>
        <Routes />
      </QueryClientProvider>
    )
  }
  ```

- With TanStack Router the same client goes into the router context and the
  router sets `defaultPreloadStaleTime: 0` ([TanStack Router](tanstack-router.md)
  § 4).

## 5. Where to look up the API

- The official docs:
  [overview](https://tanstack.com/query/latest/docs/framework/react/overview),
  [caching](https://tanstack.com/query/latest/docs/framework/react/guides/caching),
  [mutations](https://tanstack.com/query/latest/docs/framework/react/guides/mutations),
  [dependent queries](https://tanstack.com/query/latest/docs/framework/react/guides/dependent-queries),
  [Suspense](https://tanstack.com/query/latest/docs/framework/react/guides/suspense).
- `tanstack.com/query/latest` serves v5 and shows no version number: check the
  version on npm, and the signatures in the installed `.d.ts` files.

TanStack Query has no MCP server of its own configured in this plugin
(`mcp: none`).

## 6. Where the rules are

- `TSQ-BASE-*`, `TSQ-CACHE-*`, `TSQ-MUT-*`, `TSQ-PATTERN-*`, `TSQ-SSR-*`: the
  skill `tanstack-query`, which writes and fixes queries, mutations, the
  cache policy and SSR hydration.
- Review and debugging of existing Query or Router code: the skill
  `tanstack-review`, which cites these IDs.

## 7. Removed rules

Removed in 2.0.0: their mistakes fail loudly (a type error, a thrown error),
or another rule already covers them.

- `TSQ-MUT-12` Invalidate after optimism in `onSettled`: folded into
  `TSQ-MUT-10`.
- `TSQ-PATTERN-02` `useQueries` for a variable number of queries: a hook in a
  loop is `REACT-HOOK-01`, and the lint rule catches it.
- `TSQ-PATTERN-03` `useSuspenseQueries` under Suspense: folded into
  `TSQ-SSR-02`.
- `TSQ-PATTERN-05` Disable paging while `isPlaceholderData`: folded into
  `TSQ-CACHE-08`.
- `TSQ-PATTERN-06` `initialPageParam` and `getNextPageParam`: both are
  required by the types.
- `TSQ-PATTERN-09` `enabled: false` for manual triggering: `refetch()` with
  `skipToken` throws `Missing queryFn`.
- `TSQ-PATTERN-12` Prefetch and query share `queryOptions`: an alias of
  `TSQ-BASE-09`.
- `TSQ-SSR-01` No `enabled` on `useSuspenseQuery`: the option does not exist,
  so it does not compile.

## 8. Sources

- [TanStack Query docs](https://tanstack.com/query/latest/docs/framework/react/overview)
- [Caching](https://tanstack.com/query/latest/docs/framework/react/guides/caching)
- [Mutations](https://tanstack.com/query/latest/docs/framework/react/guides/mutations)
