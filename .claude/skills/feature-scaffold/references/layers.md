# What each part of a feature can be

The client app of a repository born from tc96-mono (TanStack Start admin). A capability has the same folder name in every app (`features/tasks/` in the api, the admin and the web). Inside the admin, it is cut by **who calls whom**:

```
browser ──► routes/…/<c>/*.tsx ──► features/<c>/index.ts   (or route/<c>-route.ts, see the barrel)
                                       │
       route/ · components/ · forms/ · hooks/ ─┼──► server/   (createServerFn: the browser's only door to the admin's server)
                                       │          │
                                       │          ▼
                                       │       api/      (plain functions: the admin's server ──► apps/api)
                                       │
                         lib/ · config/ · vocabulary.ts (any layer)
```

## The folders

| Folder | What it can be | Example | It never holds | Create it when |
| --- | --- | --- | --- | --- |
| `server/` | A server function (`createServerFn`) per action the browser triggers: validates its input with the domain's isomorphic contract, sets response headers (`cache-control`, `set-cookie`), reads the request (`getRequest`, `getRequestHeader`), calls `api/` or `lib/` | `list-tasks.ts` → `listTasksFn`; `sign-out.ts` → `signOutFn` relays the cleared cookies | an api call written inline, a rule, React | the feature has a loader or a mutation |
| `api/` | A plain function per call to `apps/api`, through the one typed client (`createApiClient` from `features/core/api/api-client.ts`, Eden over `type App`) or `fetch` for a non-Eden route; translates the answer: 403 → `Forbidden`, 404 → `null` or `'not-found'`, any other failure throws | `list-tasks.ts` → `listTasks(cookie, query)`; `read-session.ts`; `upstream.ts` (timeout) | `createServerFn`, React, a word for the screen | the feature talks to the api |
| `route/` | What the router mounts and reads: the page of **one state** each (`<plural>-page`, `<singular>-single-page`, `<plural>-empty-page`, `<singular>-error-page`), the component a route file mounts (`<plural>-route-page`), the URL's search schema and its defaults (`search.ts`), what a saved view keeps of it, and the loader's reads (`prefetch…`, `…Deps`). The list and single pages pick the state from the loader's answer | `tasks-page.tsx` returns the error, the empty or the list page; `search.ts` → `tasksSearch`, `tasksSearchDefaults` | the router's file, a fetch written inline | the feature has a screen |
| `components/` | A piece of screen: a list, a dialog, a property control; reads its words from the feature's `vocabulary.ts` | `task-record-preview.tsx`, `task-record-create/` | the page's frame, a request | the feature has a screen |
| `forms/` | A form's schema (Zod over the contract), its defaults, and what the browser keeps of a form between visits (`localStorage` readers) | `task-create-form-schema.ts`, `task-create-properties-storage.ts` | the form's JSX (that is `components/`), a request | the feature has a form whose rules outgrow its component |
| `hooks/` | The state of a screen action or of a screen's data: calls a server function or reads a query, keeps `idle / pending / failed`, cleans up what its effect touches | `use-task-editing.ts`, `use-sign-out.ts` | a call to `api/` | an action or a read has state beyond one component |
| `lib/` | A pure function of the capability (a guard's decision, a format, a wire mapping, an input builder) and the feature's query options (`queryOptions`: a key and the server function it calls, no I/O at import) | `task-wire.ts`, `task-options.ts`, `task-assignees-query.ts` | I/O at import, the env, React, a word | a decision deserves its own unit test, or a query is shared by two layers |
| `config/` | The feature's fixed values that are not words: its locale, the look of each value (icon, tone), the order of its properties, a preview's catalog | `locale.ts`, `task-looks.ts`, `task-create-properties.ts` | a word (that is `vocabulary.ts`), logic, the env | a fixed value is read by two files |
| `vocabulary.ts` | One file at the feature's root, beside `index.ts` and never exported by it: every word of the capability's screens, as `<c>Vocabulary` (`tasksVocabulary`): titles, labels, notices, the 403 statement and subject, the not-found and failed messages | `features/tasks/vocabulary.ts` | logic, a word another feature or the shell also shows (that one goes to the app's `config/vocabulary.ts`) | the feature has a screen or a control |
| `index.ts` | The door: `export *` of what something outside the feature imports — a route file or a sibling feature — whatever layer it lives in | `features/tasks/index.ts` | an export nobody outside imports; `export { x } from` (Bun can drop the module behind it) | always |

## The barrel

The barrel is the feature's public surface: it exports exactly what is imported from outside the feature, from any layer (`server/`, `route/`, `components/`, `hooks/`, `forms/`, `lib/`, `api/` when a sibling's `server/` calls it), and nothing else. A sibling that needs a piece the barrel lacks adds it to the barrel; it never imports a path inside the feature.

One exception: when the barrel would close an import cycle (a route's reads import a registry that imports every feature, and every feature imports this barrel), the route files import from a second door, `route/<c>-route.ts`, written with `export *` too. No other file imports it.

Why not a barrel of `server/` and the pages only: sibling features reuse components, hooks and wire mappings of a capability (a task preview inside the inbox, a task form inside the legal area). A narrow barrel pushes them to deep imports, which is the coupling the barrel exists to name.

## Outside the feature

| Place | What it can be | It never holds |
| --- | --- | --- |
| a route folder `…/<c>/index.tsx`, `…/<c>/$id.tsx` | The router's file: `validateSearch`, `loader` (a server function, or the feature's `prefetch…`), `errorComponent` (the feature's error page), `component` mounting the feature's route page. One folder per route; its parent is wherever the repository's private layout puts it | a decision, state, a word |
| `…/<c>/route.tsx` | A layout with a path, when the list and the detail share a frame or data; renders `<Outlet />` | the page of a state |
| `src/routes.ts` | When the app declares its routes in a file (`@tanstack/virtual-file-routes`), the URL of each route folder's files; the URL may be in the product's language while the folder keeps the capability's name | a route not backed by a file |
| `features/shell/` | The app's frame and its navigation: the sections of the sidebar, in order, each with its label from `config/vocabulary.ts` | a capability's rule |
| `features/core/` | What every feature shares: the api client (`api/api-client.ts`), the query registry, shared components and hooks | a capability's own code |
| `config/vocabulary.ts` | Only the words the shell and features share: `navigation` (a section's label), `access`, `shell` | a capability's own words, logic |
| `env.ts` | The one env read, called only inside server handlers | a value read at module load |

The frame a page renders in (the shell, the page's main area, a single record's frame) is the repository's choice; this skill does not name it. Read it from an existing feature.

## The shapes a feature takes

| Shape | Example | Folders | Routes | States (pages in `route/`) |
| --- | --- | --- | --- | --- |
| List and detail | `tasks` | server, api, route, components, config, lib | `<c>/index.tsx`, `<c>/$id.tsx` | list, single, empty, error |
| Detail and edit | `users` (`$id` edits the name) | server, api, route, components, forms | `<c>/index.tsx` and/or `<c>/$id.tsx` | list, single, error (no empty when the reader is always in the list) |
| Action only | sign-out | server, api, hooks, components | none | none: the failure shows beside the control |
| Guard or session | `auth` | server, api, lib, components, route | the pathless layout's `route.tsx`, a redirect-only `index.tsx` | the error boundary's page |

## The answers and where each lands

| The api answers | `api/` returns | The screen shows | Mechanism |
| --- | --- | --- | --- |
| 2xx | the value | the state's page | the loader's data |
| 401 | (never reaches a screen) | the web's sign-in | `beforeLoad` of the private layout throws `redirect` |
| 403 | `Forbidden` with `reason` | the error page with `NoPermission` | a page state, never a redirect |
| 404 | `null` (read) or `'not-found'` (write) | the error page with the way back | a page state |
| anything else | throws | the error page with "Tentar de novo" | the route's `errorComponent`, retry through `reset` or `router.invalidate()` |
| a mutation's failure | throws, or a refusal value | an alert beside the form | `try/catch` in the handler: an error boundary never sees an event handler |

## Divergence from the plugin's note

[Feature Architecture](../../../docs/architecture/feature-architecture.md) § 8.2 places "the API client and the requests" in `lib/`. A TanStack Start client in tc96-mono splits them: `server/` for the server functions, `api/` for the calls to `apps/api`, the one client in `features/core/api`, and `lib/` for pure functions and query options. The repository's `AGENTS.md` records the split; follow it there.
