# What each part of a feature can be

The client app of a repository born from tc96-mono (TanStack Start admin). A capability has the same folder name in every app (`features/tasks/` in the api, the admin and the web). Inside the admin, it is cut by **who calls whom**, and the data flows **UI → Hook → Api**:

- **UI** is a route page, a page of one state, or a component.
- **Hook** is TanStack Query's: `useSuspenseQuery` to read, `useMutation` to write. A hook of the feature's own (`hooks/`) appears only under the rule below.
- **Api** is the feature's `functions/` folder, a pair of files because the api client runs only on the admin's server: `<c>.functions.ts` (the server functions, the browser's only door) and `<c>.server.ts` (the calls to `apps/api` through the one client in `features/core/`). The suffix says where the code runs; see [functions/](#functions-three-suffixes-one-folder).

```
browser ──► routes/…/<c>/*.tsx ──► features/<c>/index.ts   (or route/<c>-route.ts, see the barrel)
                                       │
   UI      route/ · components/ ───────┤
                                       ▼
   Hook    useSuspenseQuery(lib/<c>-queries) · useMutation(lib/<c>-mutations) · hooks/ (rule below)
                                       │
                                       ▼
   Api     functions/<c>.functions.ts   (createServerFn: the browser's only door to the admin's server)
                                       │
                                       ▼
           functions/<c>.server.ts      (server only: the admin's server ──► apps/api, through features/core)

           lib/ · config/ · forms/ · vocabulary.ts (any layer)
```

## The data flow, by example

The `tasks` feature of tc96-mono. A read, opening `/tasks`:

```
URL /tasks?limit=20&offset=0
  │  validateSearch: tasksSearch                    route/search.ts
  ▼
route file: loader                                   routes/_authed/tasks/index.tsx
  │  await context.queryClient.query(tasksQueries.list(deps))      fills the cache, returns nothing
  ▼
lib/tasks-queries.ts   queryOptions: the key ['tasks', 'list', search] and its queryFn
  │  listTasksFn({ data })                          ── browser → admin's server (RPC)
  ▼
functions/tasks.functions.ts   listTasksFn: createServerFn + .validator(the domain's contract)
  │  listTasks(query)
  ▼
functions/tasks.server.ts      listTasks: createApiClient() from features/core (Eden, typed by `type App`) ── admin → apps/api
  │  translates the answer: 2xx → value · 403 → Forbidden · 404 → null · else → throw
  ▼
the query cache (dehydrated to the browser by setupRouterSsrQueryIntegration)
  ▼
route/tasks-route-page.tsx   useSearch() + useSuspenseQuery(tasksQueries.list(search)) → plain props
  ▼
route/tasks-page.tsx         picks the state: error (403) · empty · list
  ▼
components/*                 draw, with the words of vocabulary.ts
```

A write, ticking a task done:

```
components/task-completed-toggle.tsx
  │  useMutation(tasksMutations.update) · mutateAsync({ id, patch })
  ▼
lib/tasks-mutations.ts  mutationOptions: mutationKey, mutationFn → updateTaskFn, onSuccess → context.client.invalidateQueries(tasksQueries.all)
  ▼
functions/tasks.functions.ts (updateTaskFn) → functions/tasks.server.ts (updateTask) → apps/api
  ▼
expected refusal ('not-found', Forbidden) → a value → alert beside the control, nothing invalidated
unexpected failure → throws → catch → alert beside the control
success → notice in the layout + invalidateQueries → the active query reads again → the screen shows what the api holds
```

## Who does what: route file, route page, page of a state, component

| Piece | Where | Its job | It never |
| --- | --- | --- | --- |
| Route file | `routes/…/<c>/index.tsx`, `$id.tsx` | The URL's contract: `validateSearch`, `loaderDeps`, a `loader` that awaits the feature's query options into `context.queryClient` (critical data: the content, the 403, whether it exists), `errorComponent` (the feature's error page), `component` (the feature's route page) | holds state, a decision, a word, a `useQuery`; returns the data it loaded (the cache owns it) |
| Route page | `route/<plural>-route-page.tsx`, `route/<singular>-route-page.tsx` | Reads the router (`getRouteApi(…).useSearch()`, `useParams()`) and the cache (`useSuspenseQuery` with the same options the loader used), and hands the page of a state plain props | picks a state, draws, calls a server function |
| Page of a state | `route/<plural>-page.tsx`, `-single-page`, `-empty-page`, `-error-page` | Picks the state from the answer it receives as props (403 → error page, `null` → not found, none → empty, else the screen) and frames it in the repository's page frame; renders in a test without a route | reads the router or the cache; fetches |
| Component | `components/` | A piece of screen; a control that writes calls `useMutation(<c>Mutations.…)` and turns the answer into a notice or an alert | reads the router; imports a `.server.ts`; writes a `mutationFn` or a query key |

## Hooks

A hook of the feature's own, in `hooks/`, exists **only when an action has state that outlives one component**: two components show the same `pending`, a sequence spans several server functions, or an effect subscribes to the browser. Otherwise:

- a read is `useSuspenseQuery(<c>Queries.…)` in the route page, with no wrapper (`useTasks()` hides the query's options and cannot serve the loader);
- a write is `useMutation(<c>Mutations.…)` in the component that triggers it.

A hook calls a server function (through the feature's query or mutation options, or `useServerFn` for an action outside the cache), never a `.server.ts`. An effect that subscribes to the browser (`pageshow`, `storage`) removes its listener in its cleanup.

## `functions/`: three suffixes, one folder

The feature's code whose **environment** matters lives in `functions/`, and the suffix of each file says where it runs. TanStack Start builds the app twice, for the browser and for the server, and its import protection (on by default) refuses `**/*.server.*` in the browser build and `**/*.client.*` in the server build; `.functions.ts` is a naming convention with no rule of its own ([Import Protection](https://tanstack.com/start/latest/docs/framework/react/guide/import-protection), [Server Functions § File Organization](https://tanstack.com/start/latest/docs/framework/react/guide/server-functions), read on 2026-12-07).

| File | What it holds | Where it runs | Who may import it | Use it when |
| --- | --- | --- | --- | --- |
| `<c>.functions.ts` | The server functions (`createServerFn` + `.validator` with the contract): `listTasksFn`, `createTaskFn`; response headers and the request are read here | Both builds: in the browser the compiler swaps each handler for an RPC call and drops the imports only the handler used; on the server the handler runs | anything: `lib/` (query and mutation options), a hook, a loader | the browser or a loader must make the admin's server do something (a read, a write, a cookie) |
| `<c>.server.ts` | The calls to `apps/api` through `createApiClient` from `features/core` (or `fetch` for a non-Eden route) and the translation of each answer (403 → `Forbidden`, 404 → `null` or `'not-found'`, else throw); the env, the visitor's cookie | Server only: the browser build fails if a surviving import reaches it | a handler of `<c>.functions.ts`, another `.server.ts`, and tests (`bun test` does not run the Vite build) | the code touches what must never reach the browser: the api client, `API_URL`, a secret, the visitor's cookie |
| `<c>.client.ts` | Browser-only code: `window`, `localStorage`, `matchMedia` | Browser only: the server build fails if a surviving import reaches it | only the callback of a `createClientOnlyFn` (or another `.client.ts`): every screen is server-rendered first, so a component that imports it directly breaks the server build | a piece of the feature reads or writes the browser itself (a form's draft kept in `localStorage`) |

Rules:

- A `.functions.ts` and its `.server.ts` share their base name: `tasks.functions.ts` calls `tasks.server.ts`. One pair per capability; when a file grows, the pair splits by action (`list-tasks.functions.ts` + `list-tasks.server.ts`), never by kind.
- A `.client.ts` is created only when the feature has browser-only code, and is read through `createClientOnlyFn(() => …)` in the file that needs it ([Code Execution Patterns](https://tanstack.com/start/latest/docs/framework/react/guide/code-execution-patterns)).
- `features/core/api/api-client.ts` keeps no suffix: it is wrapped in `createServerOnlyFn`, so the core barrel can export it beside `isForbidden` and `NoPermission`, which the browser imports; a `.server.ts` in core could not be exported by that barrel.

What the build did in tc96-mono (`@tanstack/react-start` 1.169.4), on 2026-12-07:

| Change | Build |
| --- | --- |
| none | passes; no client chunk holds `API_URL` |
| a component imports `tasks.server.ts` | fails: `Import denied in client environment · Denied by file pattern: **/*.server.*` |
| a component reads `tasks.client.ts` inside `createClientOnlyFn` | passes |
| a component imports `tasks.client.ts` directly | fails: `Import denied in server environment · Denied by file pattern: **/*.client.*` |

## Where TanStack Query enters

Following TanStack Start's [TanStack Query guide](https://tanstack.com/start/latest/docs/framework/react/guide/tanstack-query) (read on 2026-12-07):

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

## The folders

| Folder | What it can be | Example | It never holds | Create it when |
| --- | --- | --- | --- | --- |
| `functions/` | The code whose environment matters, one suffix per environment (see [functions/](#functions-three-suffixes-one-folder)): `<c>.functions.ts` the server functions, `<c>.server.ts` the calls to `apps/api`, `<c>.client.ts` the browser-only code | `tasks.functions.ts` → `listTasksFn`; `tasks.server.ts` → `listTasks(query)` | React, a word for the screen, a rule; a `createServerFn` outside `.functions.ts`; an api call outside `.server.ts` | the feature has a read or a write (the pair), or browser-only code (`.client.ts`) |
| `route/` | What the router mounts and reads: the route page per route (`<plural>-route-page`, `<singular>-route-page`), the page of **one state** each (`<plural>-page`, `<singular>-single-page`, `<plural>-empty-page`, `<singular>-error-page`), the URL's search schema (`search.ts`) and what a saved view keeps of it | `tasks-route-page.tsx` reads the cache; `tasks-page.tsx` returns the error, the empty or the list page; `search.ts` → `tasksSearch` | the router's file, a fetch written inline | the feature has a screen |
| `components/` | A piece of screen: a list, a dialog, a property control; a control that writes calls `useMutation` with the feature's mutation options; reads its words from the feature's `vocabulary.ts` | `tasks-list.tsx`, `task-completed-toggle.tsx` | the page's frame, an import of a `.server.ts` | the feature has a screen |
| `forms/` | A form's schema (Zod over the contract) and its defaults; the `localStorage` reading of a draft goes to `functions/<c>.client.ts` | `task-create-form-schema.ts` | the form's JSX (that is `components/`), a request | a form's rules outgrow its component |
| `hooks/` | The state of an action that outlives one component (see Hooks) | `use-sign-out.ts`, `use-task-editing.ts` | an import of a `.server.ts`; a wrapper around one `useQuery` | an action's state is shared or spans server functions |
| `lib/` | The feature's query and mutation options (`<c>-queries.ts`, `<c>-mutations.ts`: keys, the server functions they call and what a write invalidates, no I/O at import) and its pure functions (a guard's decision, a URL segment's parse, a format, a wire mapping) | `tasks-queries.ts`, `tasks-mutations.ts`, `task-id.ts` → `parseTaskId` | I/O at import, the env, React, a word | the feature reads data, or a decision deserves its own unit test |
| `config/` | The feature's fixed values that are not words: its locale, the look of each value (icon, tone), the order of its properties, a preview's catalog | `locale.ts`, `task-looks.ts` | a word (that is `vocabulary.ts`), logic, the env | a fixed value is read by two files |
| `vocabulary.ts` | One file at the feature's root, beside `index.ts` and never exported by it: every word of the capability's screens, as `<c>Vocabulary` (`tasksVocabulary`) | `features/tasks/vocabulary.ts` | logic, a word another feature or the shell also shows (that one goes to the app's `config/vocabulary.ts`) | the feature has a screen or a control |
| `index.ts` | The door: `export *` of what something outside the feature imports — a route file or a sibling feature — whatever layer it lives in | `features/tasks/index.ts` | an export nobody outside imports; `export { x } from` (Bun can drop the module behind it) | always |

## The barrel

The barrel is the feature's public surface: it exports exactly what is imported from outside the feature, from any layer (`lib/`, `route/`, `components/`, `hooks/`, `forms/`, `functions/<c>.functions.ts`), and nothing else. A `.server.ts` or a `.client.ts` is never in the barrel: the barrel is imported by both builds. A sibling that needs a piece the barrel lacks adds it to the barrel; it never imports a path inside the feature. The same holds for `features/core/`: every feature imports it through `features/core/index.ts`.

One exception: when the barrel would close an import cycle (a route's reads import a registry that imports every feature, and every feature imports this barrel), the route files import from a second door, `route/<c>-route.ts`, written with `export *` too. No other file imports it.

Why not a barrel of the pages only: sibling features reuse components, hooks, query options and wire mappings of a capability (a task preview inside the inbox, a task form inside the legal area). A narrow barrel pushes them to deep imports, which is the coupling the barrel exists to name.

## Outside the feature

| Place | What it can be | It never holds |
| --- | --- | --- |
| a route folder `…/<c>/index.tsx`, `…/<c>/$id.tsx` | The route file (see "Who does what"). One folder per route; its parent is wherever the repository's private layout puts it | a decision, state, a word |
| `…/<c>/route.tsx` | A layout with a path, when the list and the detail share a frame or data; renders `<Outlet />` | the page of a state |
| `src/routes.ts` | When the app declares its routes in a file (`@tanstack/virtual-file-routes`), the URL of each route folder's files; the URL may be in the product's language while the folder keeps the capability's name | a route not backed by a file |
| `src/router.tsx` | The router and its `QueryClient` (see "Where TanStack Query enters") | a capability's query |
| `features/shell/` | The app's frame and its navigation: the sections of the sidebar, in order, each with its label from `config/vocabulary.ts` | a capability's rule |
| `features/core/` | What every feature shares, behind `index.ts`: the api client (`api/api-client.ts`, server-only through `createServerOnlyFn`), the 403 reader (`api/forbidden.ts`: `Forbidden`, `forbiddenFrom`, `isForbidden`), the access-denied content (`components/no-permission.tsx`), shared hooks | a capability's own code |
| `config/vocabulary.ts` | Only the words the shell and features share: `navigation` (a section's label), `access`, `shell` | a capability's own words, logic |
| `env.ts` | The one env read, called only inside server handlers | a value read at module load |

The frame a page renders in (the shell, the page's main area, a single record's frame) is the repository's choice; this skill does not name it. Read it from an existing feature.

## The shapes a feature takes

| Shape | Example | Folders | Routes | States (pages in `route/`) |
| --- | --- | --- | --- | --- |
| List and detail | `tasks` | functions, lib, route, components | `<c>/index.tsx`, `<c>/$id.tsx` | list, single, empty, error |
| Detail and edit | `users` (`$id` edits the name) | functions, lib, route, components, forms | `<c>/index.tsx` and/or `<c>/$id.tsx` | list, single, error (no empty when the reader is always in the list) |
| Action only | sign-out | functions, hooks, components | none | none: the failure shows beside the control |
| Guard or session | `auth` | functions, lib, components, route | the pathless layout's `route.tsx`, a redirect-only `index.tsx` | the error boundary's page |

## The answers and where each lands

| The api answers | `<c>.server.ts` returns | The screen shows | Mechanism |
| --- | --- | --- | --- |
| 2xx | the value | the state's page | the query cache, filled by the loader |
| 401 | (never reaches a screen) | the web's sign-in | `beforeLoad` of the private layout throws `redirect` |
| 403 | `Forbidden` with `reason` | the error page with `NoPermission` | a page state, never a redirect; it is cached like a value |
| 404 | `null` (read) or `'not-found'` (write) | the error page with the way back | a page state |
| anything else | throws | the error page with "Tentar de novo" | the route's `errorComponent`; the retry invalidates the feature's queries, then `router.invalidate()` |
| a mutation's failure | throws, or a refusal value | an alert beside the control | `try/catch` around `mutateAsync`: an error boundary never sees an event handler |

## Divergence from the plugin's note

[Feature Architecture](../../../docs/architecture/feature-architecture.md) § 8.2 places "the API client and the requests" in `lib/`. A TanStack Start client in tc96-mono splits them: `functions/<c>.functions.ts` for the server functions, `functions/<c>.server.ts` for the calls to `apps/api`, the one client in `features/core/api`, and `lib/` for query options and pure functions. A feature written before this structure may still hold `server/` and `api/` (and `pages/`); it keeps them until someone changes it, and a new feature never copies them. The repository's `AGENTS.md` and `docs/ARCHITECTURE.md` record the split; follow them there.
