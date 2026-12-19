---
description: What each part of a TanStack Start client feature can be, who calls whom, the functions/ suffixes, the folders, the barrel, the shapes and where each answer lands.
docs:
  - https://tanstack.com/start/latest/docs/framework/react/guide/import-protection
  - https://tanstack.com/start/latest/docs/framework/react/guide/server-functions
  - https://tanstack.com/start/latest/docs/framework/react/guide/code-execution-patterns
  - ../../../../docs/architecture/feature-architecture.md
---

# What each part of a feature can be

The client app of a repository born from tc96-mono (TanStack Start admin). A capability has the same folder name in every app (`features/tasks/` in the api, the admin and the web). Inside the admin, it is cut by **who calls whom**, and the data flows **UI → Hook → Api**:

- **UI** is a route page (`route/`), a page of one state (`pages/`, framed by a layout of `src/layouts/`), or a component.
- **Hook** is TanStack Query's: `useSuspenseQuery` to read, `useMutation` to write. A hook of the feature's own (`hooks/`) appears only under the rule below.
- **Api** is the feature's `functions/` folder, a pair of files because the api client runs only on the admin's server: `<c>.functions.ts` (the server functions, the browser's only door) and `<c>.server.ts` (the calls to `apps/api` through the one client in `features/core/`). The suffix says where the code runs; see [functions/](#functions-three-suffixes-one-folder).

```
browser ──► routes/…/<c>/*.tsx ──► features/<c>/index.ts   (or route/<c>-route.ts, see the barrel)
                                       │
   UI      route/ · pages/ · components/ ┤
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
  │  translates the answer with settle: 2xx → { ok: true } · 403/404/409/422 → { ok: false, error } · else → throw
  ▼
the query cache (dehydrated to the browser by setupRouterSsrQueryIntegration)
  ▼
route/tasks-route-page.tsx   useSearch() + useSuspenseQuery(tasksQueries.list(search)) → plain props
  ▼
pages/tasks-page.tsx         picks the state: error (!ok) · empty · list, each inside the layout
  ▼
layouts/collection-layout.tsx   the frame (title, notice region, main area); knows no capability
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
expected refusal ({ ok: false, error }) → a value → alert beside the control, nothing invalidated
unexpected failure → throws → catch → alert beside the control
success → notice in the layout + invalidateQueries → the active query reads again → the screen shows what the api holds
```

## Who does what: route file, route page, page of a state, layout, component

| Piece | Where | Its job | It never |
| --- | --- | --- | --- |
| Route file | `routes/…/<c>/index.tsx`, `$id.tsx` | The URL's contract: `validateSearch`, `loaderDeps`, a `loader` that awaits the feature's query options into `context.queryClient` (critical data: the content, the 403, whether it exists), `errorComponent` (the feature's error page), `component` (the feature's route page), `beforeLoad` (the feature's guard) | holds state, a decision, a word, a `useQuery`; returns the data it loaded (the cache owns it) |
| Route page | `route/<plural>-route-page.tsx`, `route/<singular>-route-page.tsx` | Reads the router (`getRouteApi(…).useSearch()`, `useParams()`) and the cache (`useSuspenseQuery` with the same options the loader used), and hands the page of a state plain props | picks a state, draws, calls a server function |
| Guard | `route/<name>-guard.ts` (`session-guard.ts` → `authedGuard`, `homeGuard`) | The `beforeLoad` a route file mounts: calls the server function, passes the answer to the pure decision in `lib/` (`requireSession`, `leaveForHome`), and returns the route context or throws its `redirect` | decides inline (the decision is `lib/`'s, tested without a router); reads the env; lives in the route file |
| Page of a state | `pages/<plural>-page.tsx`, `<singular>-single-page`, `<plural>-empty-page`, `<singular>-error-page` | Picks the state from the answer it receives as props (`!ok` → error page, none → empty, else the screen) and wraps it in a layout of `src/layouts/`, passing the title and the words as props; renders in a test without a route | reads the router or the cache; fetches; draws the frame itself |
| Layout (the template) | `src/layouts/<name>-layout.tsx` (`collection-layout.tsx`, `single-layout.tsx`), its store in `<name>-store.ts` | The frame a set of pages shares: the title, the notice region, the main area, the panes; creates its store when it mounts and hands it down by context | knows a capability, a word of one, or keeps a module-level store (Feature Architecture, ARCH-APP-09) |
| Component | `components/` | A piece of screen; a control that writes calls `useMutation(<c>Mutations.…)` and turns the answer into a notice or an alert | reads the router; imports a `.server.ts`; writes a `mutationFn` or a query key |

## Hooks

A hook of the feature's own, in `hooks/`, exists **only when an action has state that outlives one component**: two components show the same `pending`, a sequence spans several server functions, or an effect subscribes to the browser. Otherwise:

- a read is `useSuspenseQuery(<c>Queries.…)` in the route page, with no wrapper (`useTasks()` hides the query's options and cannot serve the loader);
- a write is `useMutation(<c>Mutations.…)` in the component that triggers it.

A hook calls a server function (through the feature's query or mutation options, or `useServerFn` for an action outside the cache), never a `.server.ts`. An effect that subscribes to the browser (`pageshow`, `storage`) removes its listener in its cleanup.

## `functions/`: three suffixes, one folder

The feature's code whose **environment** matters lives in `functions/`, and the suffix of each file says where it runs. TanStack Start builds the app twice, for the browser and for the server, and its import protection (on by default) refuses `**/*.server.*` in the browser build and `**/*.client.*` in the server build; `.functions.ts` is a naming convention with no rule of its own (TanStack Start's Import Protection and Server Functions § File Organization guides).

| File | What it holds | Where it runs | Who may import it | Use it when |
| --- | --- | --- | --- | --- |
| `<c>.functions.ts` | The server functions (`createServerFn` + `.validator` with the contract): `listTasksFn`, `createTaskFn`; response headers and the request are read here | Both builds: in the browser the compiler swaps each handler for an RPC call and drops the imports only the handler used; on the server the handler runs | anything: `lib/` (query and mutation options), a hook, a loader | the browser or a loader must make the admin's server do something (a read, a write, a cookie) |
| `<c>.server.ts` | The calls to `apps/api` through `createApiClient` from `features/core` (or `fetch` for a non-Eden route) and the translation of each answer through `settle` of `features/error` (an `Outcome`; anything unexpected throws); the env, the visitor's cookie | Server only: the browser build fails if a surviving import reaches it | a handler of `<c>.functions.ts`, another `.server.ts`, and tests (`bun test` does not run the Vite build) | the code touches what must never reach the browser: the api client, `API_URL`, a secret, the visitor's cookie |
| `<c>.client.ts` | Browser-only code: `window`, `localStorage`, `matchMedia` | Browser only: the server build fails if a surviving import reaches it | only the callback of a `createClientOnlyFn` (or another `.client.ts`): every screen is server-rendered first, so a component that imports it directly breaks the server build | a piece of the feature reads or writes the browser itself (a form's draft kept in `localStorage`) |

Rules:

- A `.functions.ts` and its `.server.ts` share their base name: `tasks.functions.ts` calls `tasks.server.ts`. One pair per capability; when a file grows, the pair splits by action (`list-tasks.functions.ts` + `list-tasks.server.ts`), never by kind.
- A `.client.ts` is created only when the feature has browser-only code, and is read through `createClientOnlyFn(() => …)` in the file that needs it (TanStack Start's Code Execution Patterns guide).
- Another feature's server code is reached only from server code: a `.server.ts` imports `features/<other>/functions/<other>.server.ts` by its path (the barrel never exports it). A module the browser can reach (a component, a hook, a `.functions.ts` whose other exports a component imports) never does: the compiler drops the imports a handler alone used, but an exported function that calls the other feature keeps its import alive, and the build fails. Split that module: the server functions stay in it, the code that calls the other feature moves to a `<name>.server.ts` beside it (for example `crm/api/lead-follow-up.ts` + `lead-follow-up.server.ts`, which calls `createTask` of tasks).
- `features/core/api/api-client.ts` keeps no suffix: it is wrapped in `createServerOnlyFn`, so the core barrel can export it beside the code the browser imports; a `.server.ts` in core could not be exported by that barrel.

What the build did in tc96-mono (`@tanstack/react-start` 1.169.4), on 2026-12-07:

| Change | Build |
| --- | --- |
| none | passes; no client chunk holds `API_URL` |
| a component imports `tasks.server.ts` | fails: `Import denied in client environment · Denied by file pattern: **/*.server.*` |
| a component reads `tasks.client.ts` inside `createClientOnlyFn` | passes |
| a component imports `tasks.client.ts` directly | fails: `Import denied in server environment · Denied by file pattern: **/*.client.*` |

## The folders

| Folder | What it can be | Example | It never holds | Create it when |
| --- | --- | --- | --- | --- |
| `functions/` | The code whose environment matters, one suffix per environment (see [functions/](#functions-three-suffixes-one-folder)): `<c>.functions.ts` the server functions, `<c>.server.ts` the calls to `apps/api`, `<c>.client.ts` the browser-only code | `tasks.functions.ts` → `listTasksFn`; `tasks.server.ts` → `listTasks(query)` | React, a word for the screen, a rule; a `createServerFn` outside `.functions.ts`; an api call outside `.server.ts` | the feature has a read or a write (the pair), or browser-only code (`.client.ts`) |
| `route/` | What the router mounts and reads: the route page per route (`<plural>-route-page`, `<singular>-route-page`), the URL's search schema (`search.ts`) and what a saved view keeps of it, and the guard a `beforeLoad` mounts (`<name>-guard.ts`) | `tasks-route-page.tsx` reads the cache; `search.ts` → `tasksSearch`; `session-guard.ts` → `authedGuard` | the router's file, a page of a state, a fetch written inline, a guard's decision (that is `lib/`) | the feature has a screen or a guard |
| `pages/` | The page of **one state** each (`<plural>-page`, `<singular>-single-page`, `<plural>-empty-page`, `<singular>-error-page`), each wrapping a layout of `src/layouts/` | `tasks-page.tsx` returns the error, the empty or the list page inside `CollectionLayout` | a read of the router or the cache, the frame's markup | the feature has a screen |
| `components/` | A piece of screen: a list, a dialog, a property control; a control that writes calls `useMutation` with the feature's mutation options; reads its words from the feature's `vocabulary.ts` | `tasks-list.tsx`, `task-completed-toggle.tsx` | the page's frame, an import of a `.server.ts` | the feature has a screen |
| `forms/` | A form's schema (Zod over the contract) and its defaults; the `localStorage` reading of a draft goes to `functions/<c>.client.ts` | `task-create-form-schema.ts` | the form's JSX (that is `components/`), a request | a form's rules outgrow its component |
| `hooks/` | The state of an action that outlives one component (see Hooks) | `use-sign-out.ts`, `use-task-editing.ts` | an import of a `.server.ts`; a wrapper around one `useQuery` | an action's state is shared or spans server functions |
| `lib/` | The feature's query and mutation options (`<c>-queries.ts`, `<c>-mutations.ts`: keys, the server functions they call and what a write invalidates, no I/O at import), the types the browser reads off a server answer (`<c>-wire.ts`, `<c>-input.ts`) and its pure functions (a guard's decision, a URL segment's parse, a format, a wire mapping) | `tasks-queries.ts`, `tasks-mutations.ts`, `task-id.ts` → `parseTaskId` | I/O at import, the env, React, a word | the feature reads data, or a decision deserves its own unit test |
| `config/` | The feature's fixed values that are not words: its locale, the look of each value (icon, tone), the order of its properties, a preview's catalog | `locale.ts`, `task-looks.ts` | a word (that is `vocabulary.ts`), logic, the env | a fixed value is read by two files |
| `vocabulary.ts` | One file at the feature's root, beside `index.ts` and never exported by it: every word of the capability's screens, as `<c>Vocabulary` (`tasksVocabulary`) | `features/tasks/vocabulary.ts`; a repository that keeps it in the feature's `config/vocabulary.ts` keeps it there | logic, a word another feature or the shell also shows (that one goes to the app's `config/vocabulary.ts`) | the feature has a screen or a control |
| `index.ts` | The door: `export *` of what something outside the feature imports — a route file or a sibling feature — whatever layer it lives in | `features/tasks/index.ts` | an export nobody outside imports; `export { x } from` (Bun can drop the module behind it) | always |

## The barrel

The barrel is the feature's public surface: it exports exactly what is imported from outside the feature, from any layer (`lib/`, `route/`, `pages/`, `components/`, `hooks/`, `forms/`, `functions/<c>.functions.ts`), and nothing else. A `.server.ts` or a `.client.ts` is never in the barrel: the barrel is imported by both builds. A sibling that needs a piece the barrel lacks adds it to the barrel; it never imports a path inside the feature. The same holds for `features/core/`: every feature imports it through `features/core/index.ts`.

One exception: when the barrel would close an import cycle (a route's reads import a registry that imports every feature, and every feature imports this barrel), the route files import from a second door, `route/<c>-route.ts`, written with `export *` too. No other file imports it.

Why not a barrel of the pages only: sibling features reuse components, hooks, query options and wire mappings of a capability (a task preview inside the inbox, a task form inside the legal area). A narrow barrel pushes them to deep imports, which is the coupling the barrel exists to name.

## Outside the feature

| Place | What it can be | It never holds |
| --- | --- | --- |
| a route folder `…/<c>/index.tsx`, `…/<c>/$id.tsx` | The route file (see "Who does what"). One folder per route; its parent is wherever the repository's private layout puts it | a decision, state, a word |
| `…/<c>/route.tsx` | A layout route with a path, when the list and the detail share data; renders `<Outlet />` | the page of a state |
| `src/layouts/` | The templates: one layout per kind of page (a collection, a single record), generic, with the title and the words as props, and its store by context (Feature Architecture, ARCH-APP-08/09) | a capability's data or word |
| `src/routes.ts` | When the app declares its routes in a file (`@tanstack/virtual-file-routes`), the URL of each route file; the URL may be in the product's language while the file keeps the capability's name. Here the file maps the URL, so the repository may name its files with dots (`$slug/tasks.index.tsx`, `tasks.$id.tsx`) instead of folders; follow the names it already uses | a route not backed by a file |
| `src/router.tsx` | The router and its `QueryClient` (see [layers-query.md](layers-query.md)) | a capability's query |
| `features/shell/` | The app's frame and its navigation: the sections of the sidebar, in order, each with its label from `config/vocabulary.ts` | a capability's rule |
| `features/core/` | What every feature shares, behind `index.ts`: the api client (`api/api-client.ts`, server-only through `createServerOnlyFn`), shared hooks | a capability's own code; the errors (`features/error`) |
| `features/error/` | The platform feature of failures, behind `index.ts`: `toAppError`, `settle`, `failureOf`, `Outcome`, `unwrap`, `throwAppError`, `readAppError`, `requirePermission`, `NoPermission`, `FramelessShell`, `AppErrorPage`, `AppNotFoundPage`, the router options ([errors.md](errors.md)) | a capability's words (they come from the route's `staticData`), an import of a capability |
| `config/vocabulary.ts` | Only the words the shell and features share: `navigation` (a section's label), `access`, `shell` | a capability's own words, logic |
| `env.ts` | The one env read, called only inside server handlers | a value read at module load |

The frame a page renders in is a layout of `src/layouts/`. Which layouts exist (for example `CollectionLayout` for a list, `SingleLayout` for one record) is the repository's; read them from an existing feature and reuse them. A repository with no `src/layouts/` yet gets one when its second page needs the same frame (Feature Architecture, ARCH-APP-08).

## The shapes a feature takes

| Shape | Example | Folders | Routes | States (pages in `pages/`) |
| --- | --- | --- | --- | --- |
| List and detail | `tasks` | functions, lib, route, pages, components | `<c>/index.tsx`, `<c>/$id.tsx` | list, single, empty, error |
| Detail and edit | `users` (`$id` edits the name) | functions, lib, route, pages, components, forms | `<c>/index.tsx` and/or `<c>/$id.tsx` | list, single, error (no empty when the reader is always in the list) |
| Action only | sign-out | functions, hooks, components | none | none: the failure shows beside the control |
| Guard or session | `auth` | functions, lib (the decisions), components, route (the guard) | none of its own: its guard is the `beforeLoad` of the pathless layout's `route.tsx` and of a redirect-only `index.tsx` | none: a failure of the guard is the router's `AppErrorPage` |

## The answers and where each lands

| The api answers | `<c>.server.ts` returns | The screen shows | Mechanism |
| --- | --- | --- | --- |
| 2xx | `{ ok: true, value }` | the state's page | the query cache, filled by the loader |
| 401 | (never reaches a screen) | the web's sign-in | `beforeLoad` of the private layout throws `redirect` |
| 403 | `{ ok: false, error: { kind: 'forbidden', reason } }` | the error page with `NoPermission` | a page state, never a redirect; it is cached like a value |
| 404 | `{ ok: false, error: { kind: 'not-found' } }` | the single page "não encontrado" with the way back | a page state |
| 409, 422 | `{ ok: false, error: { kind: 'conflict' \| 'invalid', fields } }` | an alert or the field errors beside the control | a value of the mutation |
| anything else | throws | the error page with "Tentar de novo" | the route's `errorComponent`; the retry invalidates the feature's queries, then `router.invalidate()` |
| a mutation's failure | throws, or `{ ok: false, error }` | an alert beside the control | `try/catch` around `mutateAsync`: an error boundary never sees an event handler |

## Divergence from the plugin's note

Feature Architecture § 8.2 places "the API client and the requests" in `lib/`. A TanStack Start client in tc96-mono splits them: `functions/<c>.functions.ts` for the server functions, `functions/<c>.server.ts` for the calls to `apps/api`, the one client in `features/core/api`, and `lib/` for query options and pure functions. A feature written before this structure may still hold `server/` and `api/`; it keeps them until someone moves it (see [layers-moving.md](layers-moving.md)), and a new feature never copies them. The pages of a state live in `pages/` and their frame in `src/layouts/`, as Feature Architecture places them (ARCH-APP-08, ARCH-APP-09); an app that put them in `route/` moves them to `pages/`. The repository's `AGENTS.md` and `docs/ARCHITECTURE.md` record the split; follow them there.
