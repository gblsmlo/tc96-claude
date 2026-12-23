---
name: tanstack-review
description: 'Reviews, audits or debugs existing TanStack Query and TanStack Router code in a React app, read-only, against the TSQ-* and TSR-* rules: a diff, a pull request, a feature or the whole app, or one symptom traced to its cause. Returns findings with file:line, the quoted line and the rule ID, ordered by severity, and changes nothing. Use when someone asks to review, audit or check data fetching, caching, mutations or routing, or asks why remote data or a route misbehaves: "the list does not update after saving", "why does every tab focus refetch", "the guard does not protect /admin", "the filter is lost on back", "review this PR''s queries and routes". Not for writing or fixing the code (tanstack-query, tanstack-router), a symptom whose layer is unknown (bug-hunter) or the Eden client itself (elysia).'
version: 1.0.1
rules:
  - TSQ-BASE@^1
  - TSQ-CACHE@^1
  - TSQ-MUT@^1
  - TSQ-PATTERN@^1
  - TSQ-SSR@^1
  - TSR-ROUTE@^1
  - TSR-FILE@^1
  - TSR-TREE@^1
  - TSR-MATCH@^1
  - TSR-VIRTUAL@^1
  - TSR-NAV@^1
  - TSR-SEARCH@^1
  - TSR-LOAD@^1
  - TSR-CTX@^1
  - TSR-SPLIT@^1
  - SCH@^1
  - ELYSIA-TYPE@^2
---

# tanstack-review

Judge TanStack Query and TanStack Router code against their rules, or trace a
symptom to its cause; no file changes. The rules are not repeated here: each
ID is defined once, in the skill that owns it, and this skill reads the line
there (`KNOW-01`).

| Asked to | Mode | Output |
| --- | --- | --- |
| review, audit, check a diff, a PR, a feature or the app | review | findings and passes |
| "why does X happen", a bug report, a symptom | debug | the confirmed cause, the causes ruled out, findings |

## References

| File | Holds | Read at |
| --- | --- | --- |
| [tanstack-query](../tanstack-query/SKILL.md) | the `TSQ-*` rule lines | step 1 |
| [tanstack-router](../tanstack-router/SKILL.md) | the `TSR-*` rule lines | step 1 |
| [Query examples](../tanstack-query/references/examples.md), [Router examples](../tanstack-router/references/examples.md) | the shape the code is compared against, and the one a finding's fix names | steps 4 and 6 |
| [elysia](../elysia/SKILL.md) | `ELYSIA-TYPE-08` to `-10`, `-16`: an Eden call inside a `queryFn` | step 4, when the app uses Eden |

## Stops and hand-overs

| Case | Do |
| --- | --- |
| No file in scope imports `@tanstack/react-query` or `@tanstack/react-router` | Say so; stop. |
| `@tanstack/react-query` below 5, or `@tanstack/react-router` below 1 | Stop after step 1; report `Verdict: stopped (version)`. |
| Fix the findings | After the report: `tanstack-query` for `TSQ-*`, `tanstack-router` for `TSR-*`. |
| The schema a `queryFn` parses or `validateSearch` uses | Out of scope: name the file under `Open` for `zod`. |
| A symptom whose cause may be outside the client, or that must be reproduced or fixed | The skill `bug-hunter`. What the page does at run time: `browser-inspector`. |
| No git | Scope: the files named; the read-only check: `Not run`. |

## Steps

1. **Versions and rules.** Keep `git status --short` for step 6. Read the
   installed versions (`bun pm ls @tanstack/react-query @tanstack/react-router`,
   else the lockfile) and the router plugin options (`vite.config.*`,
   `tsr.config.json`). Read the rule lines of the two owner skills once
   (`grep -hE '^- \*\*.TS[QR]-' <both SKILL.md>`). A project file with
   `defines:` for a `TSQ-*` or `TSR-*` prefix
   (`grep -rlE "^defines:.*TS[QR]-" docs`) wins; note it under `Open`.
2. **Scope.** review: the files named, else the diff
   (`git diff --name-only <base>...HEAD`, `<base>` the one named, else
   `git merge-base HEAD main`), else `src/`. Keep the files that import
   `@tanstack/*`, the route files, `vite.config.*`, and the modules that
   export `queryOptions`. A changed `routeTree.gen.ts` lists the routes the
   change touched. debug: start from the symptom's row in step 5 and widen to
   the keys and routes it names.
3. **Map.** For each query key in scope: its `queryOptions`, who reads it
   (components, loaders, prefetch), who writes or invalidates it, its
   `staleTime`. For each route in scope: its file, `validateSearch`,
   `loaderDeps`, `beforeLoad`, `loader`, error and pending components.
4. **Probe.** Each hit is a candidate, not a finding: confirm it against the
   rule line and its reason, and drop it if they do not hold.

   ```sh
   # Query client, keys, query functions, freshness
   grep -rnE "new QueryClient\(|staleTime|gcTime: 0|'static'|refetchOn(WindowFocus|Mount|Reconnect): false|networkMode" <files>
   grep -rnE "queryFn|\.json\(\)|response\.ok|signal|isPending|fetchStatus|initialData|placeholderData|keepPreviousData|isPlaceholderData" <files>
   grep -rnE "const \{[^}]*\.\.\.[a-zA-Z]+ *\} *= *use(Suspense)?Query|new Date\(|select:" <files>
   # Mutations
   grep -rnE "useMutation|mutateAsync|onMutate|onError|onSettled|onSuccess: *\([^)]*\) *=> *\{|invalidateQueries\(\)|setQueryData|getQueryData|useRef|scope:|retry:" <files>
   # Patterns and Suspense
   grep -rnE "enabled:|skipToken|useInfiniteQuery|fetchNextPage|maxPages|prefetchQuery|fetchQuery|ensureQueryData|useSuspenseQuer(y|ies)|QueryErrorResetBoundary|useQueryErrorResetBoundary|HydrationBoundary|dehydrate|'use server'" <files>
   # Routes, files, tree
   grep -rnE "createFileRoute\(|createLazyFileRoute\(|createRootRoute(WithContext)?\(|createRoute\(|<Outlet|getRouteApi|import \{[^}]*\bRoute\b[^}]*\} from|physical\(|layout\(" <files>
   # Navigation
   grep -rnE "to=\{\`|to: \`|navigate\(|to=\"\.\.?[\"/]|preload=\"render\"|defaultPreload|redirect\(|isRedirect|router\.state|useMatchRoute|useBlocker|enableBeforeUnload|mask=|linkOptions" <files>
   # Search params
   grep -rnE "validateSearch|useSearch|URLSearchParams|location\.search|useSearchParams|\.catch\(|\.default\(|fallback\(|zodValidator|search=\{\{|search: \{|retainSearchParams|stripSearchParams|parseSearch|stringifySearch|atob|btoa|redirect:" <files>
   # Loading, context, splitting
   grep -rnE "loaderDeps|beforeLoad|abortController|pendingMs|pendingMinMs|errorComponent|notFoundComponent|router\.invalidate|defaultPreloadStaleTime|\.\.\.context|undefined!|RouterProvider|codeSplittingOptions|lazyFn|\.lazy\(" <files>
   ```

   Then read what no command catches:
   - a variable the `queryFn` closes over that is missing from its key (`TSQ-BASE-03`);
   - a mutation whose writes no key covers, or a key the screen reads that no mutation invalidates (`TSQ-MUT-07`);
   - a loader and a component that build the same query separately (`TSR-LOAD-15`);
   - a value copied from a query or from search into `useState` (`REACT-PAT-03`), or route data fetched in an Effect (`REACT-EFFECT-06`);
   - a layout file without `<Outlet />`, a parent without an index route (`TSR-ROUTE-09`, `TSR-ROUTE-04`);
   - a guard whose server endpoint does not refuse on its own (`TSR-CTX-07`).
5. **Debug: from the symptom to the cause.** Check the causes in order; each
   is confirmed by the code read in step 3, or ruled out with what was read.

   | Symptom | Causes, most likely first |
   | --- | --- |
   | Saved, and the screen does not update | invalidated key does not match by prefix (`TSQ-MUT-07`, `TSQ-BASE-02`); the list is on an unmounted route, so it was only marked stale (expected); the query is disabled (`TSQ-PATTERN-10`); `staleTime: 'static'` (`TSQ-CACHE-02`); `setQueryData` mutated in place (`TSQ-MUT-08`); a copy in `useState` (`REACT-PAT-03`); the router holds a preload (`TSR-LOAD-14`); a native loader never invalidated (`TSR-LOAD-13`); loader and component use different keys (`TSR-LOAD-15`) |
   | It updates, but late; users click twice | the invalidation Promise is not returned (`TSQ-MUT-02`) |
   | Item B shows item A's data | a variable missing from the key (`TSQ-BASE-03`) |
   | A spinner that never leaves | `isPending` on a disabled query (`TSQ-BASE-07`); offline `paused` (`TSQ-BASE-08`); local `queryFn` in `online` mode (`TSQ-SSR-11`) |
   | Success with no data, or an error body on screen | `fetch` without `response.ok` (`TSQ-BASE-05`); Eden error not thrown (`ELYSIA-TYPE-09`); `select` that throws (`TSQ-PATTERN-13`); `undefined` returned (`TSQ-BASE-04`) |
   | Every tab focus or mount refetches | `staleTime` left at `0` (`TSQ-CACHE-01`); triggers turned off one by one (`TSQ-CACHE-03`) |
   | Re-renders on every refetch | `Date` or class values from the `queryFn` (`TSQ-CACHE-04`); rest destructuring (`TSQ-CACHE-05`); inline `select` (`TSQ-PATTERN-14`) |
   | A rollback restores the wrong value, or crashes | parallel writes without `scope` (`TSQ-MUT-06`); incomplete cycle (`TSQ-MUT-10`); snapshot in a ref or unchecked (`TSQ-MUT-11`) |
   | One user sees another user's data | module-scope `QueryClient` on the server (`TSQ-SSR-04`); singleton read in `beforeLoad` (`TSR-CTX-05`) |
   | The waterfall is back | different keys in loader and component (`TSR-LOAD-15`); serial suspense queries (`TSQ-SSR-02`); data fetched in `beforeLoad` (`TSR-LOAD-05`); isolated loader chunk (`TSR-SPLIT-06`); chained `enabled` (`TSQ-PATTERN-01`) |
   | A child page never appears | no `<Outlet />` (`TSR-ROUTE-09`); no index route (`TSR-ROUTE-04`); a folder or group expected to be a layout (`TSR-TREE-03`, `TSR-ROUTE-12`); `layout()` where a segment was wanted (`TSR-VIRTUAL-03`) |
   | A redirect or guard does nothing, or runs too late | `redirect()` not thrown (`TSR-NAV-10`); swallowed by `try/catch` (`TSR-NAV-11`); a guard in a component (`TSR-LOAD-06`); placeholder context never passed (`TSR-CTX-06`); no `router.invalidate()` after logout (`TSR-CTX-08`) |
   | A filter is lost on refresh, on back, or when paging | state outside search (`TSR-SEARCH-01`); an object update that drops the other keys (`TSR-SEARCH-07`); a copy in `useState` (`REACT-PAT-03`) |
   | The loader runs on every navigation or every param change | whole `search` in `loaderDeps` (`TSR-LOAD-03`); `fetchQuery` in the loader (`TSR-LOAD-16`) |
   | Data from the wrong page after changing a search param | the param is not in `loaderDeps` (`TSR-LOAD-04`) |
   | The pending screen flickers | `pendingMs` lowered with `pendingMinMs: 0` (`TSR-LOAD-08`) |
   | Analytics or a store write fires on hover | side effect in `beforeLoad` (`TSR-LOAD-12`) |

   The Devtools of each library show each key's state and each match at
   run time; when the user can open them, ask for what they show before
   guessing.
6. **Confirm, order and prove it.** Severity, then file and line:
   - **high**: data shown to the wrong user, an open redirect, a secret in the
     URL, a protected load that runs unguarded (`TSQ-SSR-04`, `TSR-CTX-05`,
     `TSR-SEARCH-16`, `TSR-SEARCH-10`, `TSR-LOAD-06`, `TSR-CTX-07`,
     `TSR-NAV-17`);
   - **medium**: wrong or stale data shown with no error, a write repeated or
     lost;
   - **low**: extra requests, extra re-renders, a decision not followed.

   | Check | Passes when |
   | --- | --- |
   | every finding has `file:line`, the quoted line, an ID, its rule line read | none without them |
   | every file of step 2 is in `Findings` or `Pass` | none missing |
   | debug: the cause is confirmed by a quoted line, the others listed as ruled out | yes |
   | `git status --short` at step 1 and now | the same |

## How to write a finding

```text
medium — `TSR-LOAD-15` — src/routes/posts.tsx:7 — `loader: ({ context }) => context.queryClient.ensureQueryData({ queryKey: ['posts'], queryFn: fetchPosts })`
The component reads postsOptions() (['posts', 'list']); the loader warms another entry and the list fetches again after render.
Fix (tanstack-router): loader: ({ context }) => context.queryClient.ensureQueryData(postsOptions()).
```

## Report

```text
tanstack-review <review|debug>: <scope>: <n> files; react-query <version>, react-router <version>
Symptom: <as reported>; Cause: <ID> — <file:line>; Ruled out: <IDs>   # debug
Findings: <severity> — <ID> — <file:line> — `<line>` — <what breaks> — Fix (<skill>): <change>
Pass: <file>
Checks: probes <hits> → <confirmed>; read-only <same | not run>
Open: <questions; project rules that differ; files for zod or elysia>
Verdict: <changes needed (<n> high, <n> medium, <n> low) | pass | stopped (<why>)>
```
