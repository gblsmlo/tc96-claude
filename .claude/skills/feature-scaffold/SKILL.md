---
name: feature-scaffold
description: 'Use when a new capability needs its screens in the client app of a repository born from tc96-mono (TanStack Start admin, one folder per route, `features/<c>/{functions,route,pages,components,forms,hooks,lib,config,vocabulary.ts}`) — "create the invoices feature in the admin", "scaffold the screens for projects", "boilerplate for a new feature", "what goes in each folder of a feature". Picks the shape (list and detail, detail and edit, action only, guard), creates only the layers it needs from templates on the UI → Hook → Api flow (`functions/<c>.functions.ts` server functions, `functions/<c>.server.ts` api calls through the shared client in features/core, `functions/<c>.client.ts` browser-only code, TanStack Query options read by the loader and the route page, mutation options that invalidate them, one page per state in `pages/` framed by a layout of `src/layouts/`, route folders, vocabulary, navigation, the barrel), writes each layer''s tests and the test-cases file, runs a probe for the structure''s known drifts, and moves an older feature from `server/` and `api/` to `functions/`. Not for whether it is a capability or where the domain lives (arch-monorepo), the api route (elysia-build), the inside of a component or hook (react-developer, react-hook), form validation (react-form), route mechanics beyond the scaffold (tanstack-router) or a journey test (playwright-build).'
source: "[Feature Architecture](../../docs/architecture/feature-architecture.md)"
tags:
  - skill
  - architecture
  - react
  - tanstack
  - scaffold
---

# feature-scaffold

> **Source:** [Feature Architecture](../../docs/architecture/feature-architecture.md) § 8.2 (the client app); TanStack Start's [Server Functions](https://tanstack.com/start/latest/docs/framework/react/guide/server-functions) and [TanStack Query](https://tanstack.com/start/latest/docs/framework/react/guide/tanstack-query) guides (read on 2026-12-07); the target repository's own `AGENTS.md` and `docs/ARCHITECTURE.md` § 7, which win where they differ. The data flow, its map, the hooks rule, where TanStack Query enters and who does what between a route file, a route page, a page of a state and a component are in [layers.md](references/layers.md); the code is in [templates.md](references/templates.md). How a failure travels from the api to the screen (the error contract, `Outcome`, the platform feature `features/error`) is in [errors.md](references/errors.md).

Builds the client-app part of one capability so that it already follows the structure. The data flows **UI → Hook → Api**: a route page or a component (UI) reads with `useSuspenseQuery` and writes with `useMutation` (Hook), through a server function in `functions/<c>.functions.ts`, the browser's only door, to a call in `functions/<c>.server.ts`, the only place that reaches `apps/api`, through the one client in `features/core/` (Api). The suffix says where a file runs: `.functions.ts` in both builds, `.server.ts` only on the server, `.client.ts` only in the browser; TanStack Start's import protection fails the build when a `.server.ts` reaches the browser or a `.client.ts` reaches the server. The loader fills the query cache, the route page (`route/`) reads it, a page of a state (`pages/`) only picks the state from its props and wraps it in a layout of `src/layouts/` (the template: the frame a set of pages shares, as `arch-app` places it), and a saved change invalidates the feature's queries. Every route is a folder (or a file `src/routes.ts` declares), every word comes from the feature's own `vocabulary.ts`, and the barrel exports exactly what the outside imports. Which layouts exist is the repository's; reuse them.

```
URL ─► route file (validateSearch, loader: await queryClient.query(<c>Queries.…)) ─► route page (useSuspenseQuery)
    ─► pages/ page of a state (picks: error · empty · screen, inside a layout of src/layouts/) ─► components (useMutation(lib/<c>-mutations) ─► invalidateQueries)
lib/<c>-queries.ts ─► functions/<c>.functions.ts (createServerFn + .validator) ─► functions/<c>.server.ts (createApiClient from features/core) ─► apps/api
```

## Scope

| The question is… | Go to |
| --- | --- |
| is this a capability? which package owns it? | `arch-monorepo` |
| where does a piece go in an app I am not scaffolding | `arch-app`, `react-structure` |
| the api route, its schema, `type App` | `elysia-build`, `elysia-schema`, `elysia-eden` |
| the domain, the store, the migration | `arch-monorepo`, `drizzle-*` |
| **the folders, files, routes and tests of the capability in the client app** | **this skill** |
| the component or hook once it exists | `react-developer`, `react-hook`, `react-form` |
| the test-case tree beyond this feature's file | `test-management` |
| the browser journey | `playwright-build` |

## Step 0 — Confirm the target

Run from the repository root:

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probe.sh" . --structure
```

It checks the markers of the structure (`apps/admin/src/routes/_authed/route.tsx`, `features/*/functions/` or the older `features/*/server/`, `config/vocabulary.ts`, `test-cases/`). If one is missing, the repository has not adopted it: stop and route to `arch-app`. Then read the repository's `AGENTS.md` (the client-app rules, the scoped test commands), how it declares routes (`src/routes.ts` with virtual file routes, or the file tree alone) and one existing feature end to end, for the page frame and the shell it uses; the repository wins over this skill.

## Step 1 — Gather the input

Ask once, as one list, only for what the code cannot tell:

1. The capability's folder name (plural, `invoices`), its singular (`invoice`) and its title in the product's language.
2. The api routes it calls, as `type App` already exposes them. **If a route does not exist, stop**: the api comes first (`elysia-build`), and the domain before it.
3. The permission resource (`invoice:<action>`), which decides the 403 states.
4. The shape (Step 2), unless the routes make it obvious.

## Step 2 — Pick the shape

| Shape | When | Layers it creates |
| --- | --- | --- |
| **List and detail** | the capability has a collection and one item (`tasks`) | `functions/` (the pair), `lib/` (the query options, the id's parse), `components/`, `route/` (the two route pages; search), `pages/` (list, single, empty, error), routes `<c>/index.tsx` and `<c>/$id.tsx`, `vocabulary.ts`, navigation |
| **Detail and edit** | one item reached from elsewhere, edited in place (`users/$id`) | `functions/` (the pair), `lib/` (the query options), `components/` (the form), `forms/` (its schema), `route/` (the route page), `pages/` (single, error), route `<c>/$id.tsx`, `vocabulary.ts` |
| **Action only** | a verb with no screen of its own (sign-out) | `functions/` (the pair), `hooks/`, one `components/` piece, `vocabulary.ts` |
| **Guard or session** | access decided before the screen (`auth`) | `functions/` (the pair), `lib/` (the pure decision), `route/` (`<name>-guard.ts`, the `beforeLoad` the layout mounts), `vocabulary.ts`; no route folder of its own: the pathless layout's `route.tsx` mounts the guard |

Create only the layers of the shape. An empty folder is never scaffolded: `lib/` appears when the feature reads data or a pure function deserves its own test, `hooks/` only when an action's state outlives one component (see [Hooks](references/layers.md#hooks)), `forms/` when a form's rules outgrow its component, `config/` when a fixed value that is not a word is read twice. The full table of what each folder can be is in [layers.md](references/layers.md).

## Step 3 — Write the files

Copy the shape's templates from [templates.md](references/templates.md), renaming `invoices` / `invoice` / `Invoice` / `Invoices`. Order, so the typecheck guides each step:

0. Before the first feature that needs them: the shared client in `features/core/` (`api/api-client.ts`, behind `index.ts`), the error contract (`@<scope>/errors/contract`) with the platform feature `features/error/` ([errors.md](references/errors.md)), and the `QueryClient` of `src/router.tsx` (created in `getRouter`, with `staleTime`, through `setupRouterSsrQueryIntegration`). The probe's F16, F17 and F22 say whether they are there.
1. `functions/<c>.server.ts` — one plain function per api call: Eden through `createApiClient()` imported from `features/core`'s barrel, its answer returned through `settle` of `features/error` as an `Outcome` (403, 404, 409, 422 a value; anything else throws). Several calls in one answer: `failureOf` on the first error, then `succeeded`.
2. `functions/<c>.functions.ts` — one `createServerFn` per function of the `.server.ts`: `.validator()` with the domain's isomorphic contract (`@<scope>/<c>/contract`), the handler calls the `.server.ts`. Nothing else lives there. `functions/<c>.client.ts` only when the feature has browser-only code, read through `createClientOnlyFn`. The pair splits by action when it grows (`list-<c>.functions.ts` + `list-<c>.server.ts`).
3. `features/<c>/vocabulary.ts`, or `features/<c>/config/vocabulary.ts` where the repository keeps it there (`<c>Vocabulary`, every word of the screens, internal: never in `index.ts`) and, for a list, the section's label in the app's `config/vocabulary.ts` (`navigation`) and its entry in `features/shell/navigation`. The capability adds `forbidden: { statement, subject }` and `listError`; the words of every refusal (the reasons, "Verificar de novo", "Tentar de novo") are `features/error`'s. Words the shell and features share (`shell`, `navigation`) stay in the app's file.
4. `lib/<c>-queries.ts` — `<c>Queries.all` and one `queryOptions` per read, the key carrying the search or the id, the `queryFn` the server function; `lib/<c>-mutations.ts` — one `mutationOptions` per write, its `mutationFn` the server function, its `onSuccess` invalidating `<c>Queries.all` through `context.client` when `result.ok` and nothing on a refusal; then `config/`, the rest of `lib/`, `forms/` when the shape needs them; then `components/` (a control that writes calls `useMutation(<c>Mutations.…)` and turns the answer into a notice or an alert); then `config/route-data.ts` (`access` and `record` from the vocabulary, for the router's error pages); then `pages/` — one page per state that loaded (no error page: a failure is the router's `AppErrorPage` or `AppNotFoundPage`), each wrapping the layout of `src/layouts/` the repository's other pages of that kind use (picks the state from its props, never reads the router or the cache); then `route/` — the route page per route (reads the router and `useSuspenseQuery` with the loader's options, hands plain props), `search.ts` with the URL's schema.
5. `index.ts` — `export *` only, of what a route file or a sibling feature imports. If the barrel would close an import cycle, the route files import from `route/<c>-route.ts` instead (see [layers.md](references/layers.md#the-barrel)).
6. Routes, one folder per route: `<c>/index.tsx` and `<c>/$id.tsx` under the private layout, each with `staticData` from `<c>RouteData`, a `loader` that `unwrap`s `await context.queryClient.query(<c>Queries.…)` and returns nothing (no `errorComponent`, no `notFoundComponent`) and, for the list, `validateSearch` and `loaderDeps`. A route file only declares the URL's contract and mounts the route page. If the app declares its routes in `src/routes.ts`, add each file there with the product's URL.
7. Run the app's build once: it regenerates `routeTree.gen.ts`, which is never edited by hand.

### Moving an older feature

A feature with `server/` and `api/` moves to `functions/` in one change, in the order of [layers.md § Moving a feature](references/layers.md#moving-a-feature-from-server-and-api): baseline runs, the types and pure code the browser reads out of `api/` into `lib/`, the merge, the rewire of imports and `mock.module` paths, one spread mock per merged module, the feature's queries out of the registry, the build, the same counts. Writes that reload with `router.invalidate()` move to mutation options in a later change of their own.

## Step 4 — Write the tests and the cases

| Layer | Test | Where |
| --- | --- | --- |
| `functions/<c>.server.ts` | each answer: `{ ok: true }`, a 403 with its reason and a 404 as `{ ok: false }`, any other status throws | `apps/admin/test/<c>.test.ts`, inside `inRequest(visitorRequest(cookie))` with a spy on `fetch` |
| `pages/` | each state renders its title and its way out | the app's page test file, with the repository's render helper when it has one (lemind: `renderInRouter` of `test/support/router`), else `renderToStaticMarkup` inside a bare router and a `QueryClientProvider` |
| `lib/` | the query keys (the search or the id in the key, every read under `all`), what each write invalidates (a saved change: `all`; a refusal: nothing), and the pure decision, both sides of each limit | `apps/admin/test/<c>-lib.test.ts` |
| `route/` route pages | they read the router and the cache: no render test | the journey |
| routes | the app's route test, when it has one (a page outside the private layout, a dotted route name) | — |
| journey | what only the browser runs: the form's submit, the box that saves, the link to one item, the 403 page, the check-again | `apps/playwright/src/<c>/*.e2e.ts` with `<c>-fixtures.ts`, tagged `@<c>` |

Then write `test-cases/<area>/<c>.md` (or one file per scenario group under `test-cases/<c>/`, when the repository keeps a folder per capability) from the template: one scenario per acceptance criterion, each with its proof, the gaps listed with who decides (`test-management`). A click in a handler has no proof below e2e while the admin has no DOM preload: write it as a gap, never as a passing render test.

## Step 5 — Verify, then report

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/probe.sh" . invoices    # the feature's drifts: exit 0 clean, 1 with hits
cd apps/admin && bun run typecheck && bun test ./test/invoices.test.ts ./test/invoices-lib.test.ts   # plus the page and route test files the repository has
bun run build                                              # in the app, once: the route tree, and the client bundle without the api client
bun run --filter '<scope>/boundaries' test                 # from the root: imports and barrels
cd apps/playwright && bun --bun --env-file=.env.example playwright test --list src/invoices/
```

Pass `./` paths to `bun test`: a bare word matches by substring. Report the files created per layer, the shape chosen and why, each run with time, files, tests, passed, failed, skipped, the gaps of the cases file, and what did not run (the e2e needs the suite's `.env` and the three apps).

## Self-check

- [ ] The api routes existed before the scaffold; no client file invents a payload type.
- [ ] No `createServerFn` outside `functions/*.functions.ts`; every `.functions.ts` has its `.server.ts`; no `.server.ts` or `.client.ts` imported by a component, hook, page or barrel (a `.client.ts` only inside `createClientOnlyFn`); the build passes, which proves it; the api client comes from `features/core`'s barrel, `settle`, `Outcome` and the error pages from `features/error`'s.
- [ ] Reads go loader → cache → route page: the loader awaits `queryClient.query` with the same options the route page passes to `useSuspenseQuery`; a page of a state never reads the router or the cache.
- [ ] A write is `useMutation` with the feature's `lib/<c>-mutations.ts`, which invalidates the feature's queries on a saved change and nothing on a refusal; no `mutationFn` or query key written in a component; no `router.invalidate()` after a mutation; a hook in `hooks/` only when an action's state outlives one component, never a wrapper around one query.
- [ ] One page per state, in `pages/`, wrapping a layout of `src/layouts/`; `route/` holds only route pages, the search and the guard; a 403 is a page, never a redirect or the error boundary; an expected failure is an `Outcome`, never a throw.
- [ ] No route and no feature has its own error page, `errorComponent` or `notFoundComponent`: every failure is thrown (`unwrap`, `requirePermission`, `notFound()`) and shown by the router's pages in the error template, without navigation; every route is a folder under the private layout, declared in `src/routes.ts` when the app has one.
- [ ] No word written in a component: the words in `features/<c>/vocabulary.ts` (or its `config/vocabulary.ts`), fixed values in `features/<c>/config/`; the app's `config/vocabulary.ts` gained only the section's label, `features/shell` only its entry.
- [ ] The barrel is `export *` only, of what the outside imports; no file outside the feature imports a path inside it but `route/<c>-route.ts`, and another feature's `.server.ts` reaching `functions/<c>.server.ts`.
- [ ] With a query registry in `features/core/query/`: only catalogs several features read stay there; the feature's own reads are in `lib/<c>-queries.ts`, with the same keys.
- [ ] Each layer created has its test; each criterion has a scenario; each unproven one is a gap with an owner.
- [ ] The probe ran clean, or each hit is justified in the report.
