# What each part of a feature can be

The client app of a repository born from tc96-mono (TanStack Start admin). A capability has the same folder name in every app (`features/tasks/` in the api, the admin and the web). Inside the admin, it is cut by **who calls whom**:

```
browser ──► routes/_authed/<c>/*.tsx ──► features/<c>/index.ts
                                            │
             components/ · hooks/ · pages/ ─┼──► server/   (createServerFn: the browser's only door to the admin's server)
                                            │       │
                                            │       ▼
                                            │    api/      (plain functions: the admin's server ──► apps/api)
                                            │
                                    lib/ (pure, any layer)
```

## The folders

| Folder | What it can be | Example | It never holds | Create it when |
| --- | --- | --- | --- | --- |
| `server/` | A server function (`createServerFn`) per action the browser triggers: validates its input with the domain's isomorphic contract, sets response headers (`cache-control`, `set-cookie`), reads the request (`getRequest`), calls `api/` or `lib/` | `list-tasks.ts` → `listTasksFn`; `sign-out.ts` → `signOutFn` relays the cleared cookies | an api call written inline, a rule, React | the feature has a loader or a mutation |
| `api/` | A plain function per call to `apps/api`, through the one typed client (`createApiClient`, Eden over `type App`) or `fetch` for a non-Eden route; translates the answer: 403 → `Forbidden`, 404 → `null` or `'not-found'`, any other failure throws. Also the readers of the api's answers (`forbiddenFrom`, `isForbidden`) | `list-tasks.ts` → `listTasks(query)`; `read-session.ts`; `upstream.ts` (timeout) | `createServerFn`, React, a word for the screen | the feature talks to the api |
| `lib/` | A pure function of the capability: a guard's decision, a format, a cookie's shape, a URL rule | `require-session.ts`; `return-to.ts` (`absoluteReturnTo`) | I/O, the env, React | a decision deserves its own unit test |
| `hooks/` | The state of a screen action: calls a server function, keeps `idle / pending / failed`, cleans up what its effect touches | `use-sign-out.ts` | a call to `api/`, a fetch on mount for first-render data (that is the loader) | an action has state beyond one component |
| `components/` | A piece of screen: a list, a form, a toggle; reads its words from the feature's `vocabulary.ts`, posts notices through `useWorkspace` | `tasks-list.tsx`, `task-create-form.tsx`, `session-account.tsx` | the frame (title, notice region), a request | always, for a screen |
| `pages/` | The screen of **one state**, wrapping `WorkspaceLayout`: `<plural>-page` (the list), `<singular>-single-page` (one), `<plural>-empty-page` (none yet), `<singular>-error-page` (403 with its reason, not found, failed). The list and single pages pick the state from the loader's answer | `tasks-page.tsx` returns the error, the empty or the list page | a fetch, the router's file | the feature has a screen |
| `vocabulary.ts` | One file at the feature's root, beside `index.ts` and never exported by it: every word of the capability's screens, as `<c>Vocabulary` (`tasksVocabulary`): titles, labels, notices, the 403 statement and subject, the not-found and failed messages | `features/tasks/vocabulary.ts` | logic, a word another feature or a layout also shows (that one goes to the app's `config/vocabulary.ts`) | the feature has a screen or a control |
| `index.ts` | The door: `export *` of what the routes use (pages, server functions) and of what a sibling feature reuses | `features/tasks/index.ts` | `export { x } from` (Bun can drop the module behind it) | always |

Outside the feature:

| Place | What it can be | It never holds |
| --- | --- | --- |
| `routes/_authed/<c>/index.tsx`, `$id.tsx` | The router's file: `validateSearch`, `loader` (a server function), `errorComponent` (the feature's error page with `failure="failed"`), `component` mounting the page | a decision, state, a word |
| `routes/_authed/<c>/route.tsx` | A layout with a path, when the list and the detail share a frame or data; renders `<Outlet />` | the page of a state |
| `routes/_authed/route.tsx` | The private layout: `beforeLoad` with the session guard, the shell, its error boundary page | a capability |
| `layouts/` | A frame that knows no capability (`AdminShell`, `WorkspaceLayout`), its store created on mount and passed by context | a capability's word or data |
| `config/vocabulary.ts` | Only the words the layouts and features share: `shell`, `navigation` (a section's label), `access` (the access-denied content) | a capability's own words, logic |
| `config/navigation.ts` | The shell's sections, in order | a capability's rule |
| `config/constants.ts` | Fixed values (`FIRST_PAGE`) | the env |
| `server/env.ts` | The one env read, `createServerOnlyFn`, called only inside server handlers | a value read at module load |

## The shapes a feature takes

| Shape | Example in tc96-mono | Folders | Routes | States (pages) |
| --- | --- | --- | --- | --- |
| List and detail | `tasks` | server, api, components, pages | `<c>/index.tsx`, `<c>/$id.tsx` | list, single, empty, error |
| Detail and edit | `users` (`$id` edits the name) | server, api, components, pages | `<c>/index.tsx` and/or `<c>/$id.tsx` | list, single, error (no empty when the reader is always in the list) |
| Action only | sign-out | server, api, hooks, components | none | none: the failure shows beside the control |
| Guard or session | `auth` | server, api, lib, components, pages | the pathless layout's `route.tsx`, a redirect-only `index.tsx` | the error boundary's page |

## The answers and where each lands

| The api answers | `api/` returns | The screen shows | Mechanism |
| --- | --- | --- | --- |
| 2xx | the value | the state's page | the loader's data |
| 401 | (never reaches a screen) | the web's sign-in | `beforeLoad` of `_authed/route.tsx` throws `redirect` |
| 403 | `Forbidden` with `reason` | the error page with `NoPermission` | a page state, never a redirect |
| 404 | `null` (read) or `'not-found'` (write) | the error page with the way back | a page state |
| anything else | throws | the error page with "Tentar de novo" | the route's `errorComponent`, retry through `router.invalidate()` |
| a mutation's failure | throws, or a refusal value | an alert beside the form | `try/catch` in the handler: an error boundary never sees an event handler |

## Divergence from the plugin's note

[Feature Architecture](../../../docs/architecture/feature-architecture.md) § 8.2 places "the API client and the requests" in `lib/`. A TanStack Start client in tc96-mono splits them: `server/` for the server functions, `api/` for the calls to `apps/api`, `lib/` for pure functions only. The repository's `AGENTS.md` records the split; follow it there.
