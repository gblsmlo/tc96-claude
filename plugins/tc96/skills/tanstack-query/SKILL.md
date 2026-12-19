---
name: tanstack-query
description: Writes TanStack Query v5 code (queries, mutations, staleTime, optimistic updates, paging) for server data. Not for URL state or loaders (tanstack-router) or a verdict on existing code (tanstack-review).
docs:
  - /websites/tanstack_query
  - ../../docs/tanstack/tanstack-query.md
  - ../../docs/tanstack/tanstack-query-fundamentals.md
  - ../../docs/tanstack/tanstack-query-cache-and-freshness.md
  - ../../docs/tanstack/tanstack-query-mutations-and-invalidation.md
  - ../../docs/tanstack/tanstack-query-query-patterns.md
  - ../../docs/tanstack/tanstack-query-suspense-and-ssr.md
  - ../../docs/tanstack/tanstack-router-data-loading.md
tags:
  - skill
  - tanstack-query
  - react
rules:
  - REACT-FORM
  - TSQ-BASE
  - TSQ-CACHE
  - TSQ-MUT
  - TSQ-PATTERN
  - TSQ-SSR
  - TSR-LOAD
hooks:
  PostToolUse:
    - matcher: "Edit|Write|MultiEdit"
      hooks:
        - type: command
          command: 'bash -c ''for d in "$CLAUDE_PROJECT_DIR/.claude/hooks" "${CLAUDE_PLUGIN_ROOT:-/nonexistent}/hooks"; do [ -x "$d/biome-format.sh" ] && exec "$d/biome-format.sh"; done; exit 0'''
---

# tanstack-query

Write or change code whose data comes from a server that someone else can change: its keys,
reads, freshness, writes and invalidation, optimistic updates, paging and prefetch. The rule
bodies live only in the docs notes below; this file routes to them and says what to check. For
a signature in the installed version, query Context7 with the id in `docs:`.

## References

Open only the row's note and section, when the step needs it. Open the hub only to walk a § 5
decision tree you cannot decide without.

| File | Holds | Read at |
| --- | --- | --- |
| [query hub](../../docs/tanstack/tanstack-query.md) | the mental model, § 5 decision trees, § 5.1 diagnosis by symptom | step 1, when a tree decides |
| [fundamentals](../../docs/tanstack/tanstack-query-fundamentals.md) | `QueryClient`, keys, `queryFn`, `status`, `queryOptions` | step 1, row "Read remote data" |
| [cache-and-freshness](../../docs/tanstack/tanstack-query-cache-and-freshness.md) | `staleTime`, `gcTime`, refetch triggers | step 1, row "Freshness" |
| [mutations-and-invalidation](../../docs/tanstack/tanstack-query-mutations-and-invalidation.md) | `useMutation`, invalidation, `setQueryData`, optimistic updates | step 1, rows "Write and invalidate" and "Optimistic update" |
| [query-patterns](../../docs/tanstack/tanstack-query-query-patterns.md) | paging, infinite, dependent, parallel, lazy, `select` | step 1, rows "Paginated or infinite list" and "Dependent, parallel, lazy, `select`" |
| [suspense-and-ssr](../../docs/tanstack/tanstack-query-suspense-and-ssr.md) | Suspense, hydration, cancellation | step 1, row "Suspense, SSR, cancellation" |
| [data-loading](../../docs/tanstack/tanstack-router-data-loading.md) | the Query integration in a route loader | step 1, row "Route loader" |
| [../tanstack-review/scripts/probes.sh](../tanstack-review/scripts/probes.sh) | the probes of this family | step 4 |
| project `docs/foundations/` and `docs/stack/` | the rules in force for the prefixes in `rules:`; the plugin note is the fallback | before the first step |

## When this skill stops or hands over

| Case | Do |
| --- | --- |
| State that belongs to the URL (filter, page, tab), or a route loader | `tanstack-router` |
| Why existing code misbehaves, or a review of it | `tanstack-review` |
| Ephemeral UI state, component structure | `react-developer` |
| Freshness decided by server headers | `http-cache` |
| An Eden client as `queryFn` (it must throw) | `elysia-eden` |
| A question only | Answer from the note's section with its ID. Write nothing. |
| The project's doc for a prefix in `rules:` has another major version, or lists the rule in `local-changes` | Follow the project and report the difference. |

## Steps

1. **Pick the task and read its note.** The check column is what must hold before step 4.

   | Task | Read | Passes when |
   | --- | --- | --- |
   | Read remote data | fundamentals § 3-5, § 7 | `QueryClient` outside render (`TSQ-BASE-01`); every variable the `queryFn` reads is in the key (`-03`); absent data is `null` (`-04`); throw on `!res.ok` (`-05`); one exported `queryOptions` per data, shared by every consumer (`-09`) |
   | Freshness | cache-and-freshness § 2-4 | explicit `staleTime` chosen by volatility (`TSQ-CACHE-01`); never `'static'` on data a mutation changes (`-02`); `staleTime` calibrated before any trigger is switched off (`-03`) |
   | Write and invalidate | mutations-and-invalidation § 2-4 | writes in `useMutation` (`TSQ-MUT-01`); the callback **returns** the invalidation Promise (`-02`); cache work in `useMutation`, toast/navigate in `mutate` (`-03`); the narrowest prefix that covers the effect (`-07`); `setQueryData` immutable and `undefined`-safe (`-08`, `-09`) |
   | Optimistic update | mutations-and-invalidation § 5 | one layer picked first (step 3); `cancelQueries`, snapshot returned from `onMutate`, `setQueryData`, rollback in `onError`, invalidate in `onSettled` (`TSQ-MUT-10`, `-11`, `-12`) |
   | Paginated or infinite list | query-patterns § 3-4 | page in the key + `placeholderData: keepPreviousData` (`TSQ-PATTERN-04`); controls disabled while `isPlaceholderData` (`-05`); `initialPageParam` + `getNextPageParam` (`-06`); `fetchNextPage` guarded (`-07`); `maxPages` (`-08`) |
   | Dependent, parallel, lazy, `select` | query-patterns § 2, § 5-7 | the waterfall is justified (`TSQ-PATTERN-01`); a variable count uses `useQueries` (`-02`); manual trigger is `enabled: false` (`-09`) |
   | Route loader | data-loading § 8 | a cache-respecting read with the component's `queryOptions` (`TSR-LOAD-15`, `-16`); router has `defaultPreloadStaleTime: 0` (`TSR-LOAD-14`) |
   | Suspense, SSR, cancellation | suspense-and-ssr | one `QueryClient` per request on the server (`TSQ-SSR-04`); client `staleTime` > 0 (`-05`); `queryFn` passes `signal` (`-10`) |

2. **Write the callbacks as v5 has them** (verified on `@tanstack/query-core` 5.104.5):

   ```ts
   onMutate:  (variables, context) => onMutateResult
   onError:   (error, variables, onMutateResult, context) => …
   onSuccess: (data, variables, onMutateResult, context) => …
   onSettled: (data, error, variables, onMutateResult, context) => …
   ```

   The snapshot `onMutate` returns arrives as `onMutateResult`, the third argument. The last,
   `context`, is `MutationFunctionContext` (`client`, `meta`, `mutationKey`), so a rollback
   reading `context.previous` restores nothing and fails silently (`TSQ-MUT-11`).

   5.104.5 also deprecates `ensureQueryData`, `fetchQuery` and `prefetchQuery` in favour of
   `queryClient.query()`: `query({ ...options, staleTime: 'static' })` is the cache-respecting
   read. Use whichever the installed types do not mark deprecated.

3. **Pick the optimistic layer** (never both in one flow; the optimistic value is never the source
   of truth, `REACT-FORM-07`).

   | Optimism lives in… | Use |
   | --- | --- |
   | one place, inside a form or Action | `useOptimistic` (skill `react-developer`) |
   | several places, or it must survive navigation | the cache cycle of step 1 (`TSQ-MUT-10`) |
   | one row of a list, no cache write needed | render the mutation's `variables` while `isPending` |

4. **Self-check.**

   ```bash
   bash "${CLAUDE_SKILL_DIR}/../tanstack-review/scripts/probes.sh" src query
   bunx tsc --noEmit
   ```

   Treat each probe hit in a file you touched as a defect to fix or to justify.

## Report

Per query and mutation: the key, the `staleTime`, what it invalidates and what it deliberately
leaves alone, with the IDs behind each choice. Then what you did not verify.

## Related skills

| Situation | Skill |
| --- | --- |
| URL state, route loaders | `tanstack-router` |
| A review or a symptom in existing code | `tanstack-review` |
| Component interior, `useOptimistic` | `react-developer` |
