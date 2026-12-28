---
name: tanstack-router
description: 'Writes or fixes TanStack Router v1 code in React (route files and the route tree, layouts, Link and navigate, redirect and route guards, typed search params with validateSearch, loader, beforeLoad, loaderDeps, pending and error screens, router context, code splitting, virtual file routes), against the TSR-* rules it holds and the SCH-* rules. Use whenever a change or bug is about routing or URL state, even if the router is not named: a child page that never appears, a filter lost on refresh or on the back button, ?page=banana reaching a component, a guard that runs after the protected data loaded, a redirect that does nothing, a login that sends the user to another site, data stale after a save while the query cache is right, a spinner that flickers on every navigation. Not for the query cache itself (tanstack-query) or a review or audit (tanstack-review).'
version: 1.1.0
defines: [TSR-ROUTE, TSR-FILE, TSR-TREE, TSR-MATCH, TSR-VIRTUAL, TSR-NAV, TSR-SEARCH, TSR-LOAD, TSR-CTX, TSR-SPLIT]
rules:
  - SCH@^1
  - TSQ-BASE@^1
  - TSQ-SSR@^1
---

# tanstack-router

Write or fix routing code with TanStack Router v1. The rules are below; the
API comes from
[tanstack.com/router](https://tanstack.com/router/latest/docs/framework/react/overview);
the setup and the version line are in
[TanStack Router](../../docs/stack/typescript/tanstack-router.md) §§ 3 and 4.
The code that applies the rules is in [examples](references/examples.md).

## Stops and hand-overs

| Case | Do |
| --- | --- |
| `@tanstack/react-router` below 1, or a project on another router | Stop: the rules are for TanStack Router v1. |
| Review, audit, "why does this route not render" with no change asked | The skill `tanstack-review`. |
| The query a loader warms: its key, `staleTime`, invalidation after a mutation | The skill `tanstack-query`; `ensureQueryData` in the loader stays here. |
| The schema a search param is validated with | The skill `zod`; `validateSearch` and its fallbacks stay here. |
| Moving to code-based or virtual file routes, or turning off generated types | Ask first: a recorded decision (`TSR-TREE-04`, `TSR-VIRTUAL-01`, `TSR-FILE-04`). |
| A package to install or a version to change | Ask first. |

## Steps

1. **Version, conventions and project rules.** Read the installed
   `@tanstack/react-router` and the router plugin options in `vite.config.*`
   or `tsr.config.json`: `routesDirectory`, `routeToken`, `indexToken`,
   `routeFilePrefix`, `routeFileIgnorePrefix`, `virtualRouteConfig`,
   `autoCodeSplitting` (`TSR-FILE-02`). A project file with `defines:` for a
   `TSR-*` prefix (`grep -rlE "^defines:.*TSR-" docs`) wins over this skill;
   say so under `Open`.
2. **Scope.** The route asked for, its ancestors up to `__root.tsx` (their
   `beforeLoad`, context and search schema reach it), its children, the
   components that link to it, and their tests.
3. **Decide before writing.**
   - Kind of route: dynamic segment, splat, layout with a path, pathless layout
     (`_name`), or a route out of its parent's layout (`name_`); the tree
     follows shared layout and data, not path likeness (`TSR-TREE-01`).
   - State: anything that must survive a refresh, be shared by link or answer
     the back button is a search param with a schema (`TSR-SEARCH-01`);
     anything else stays in the component.
   - Data the first render needs comes from the `loader`; an access check goes
     in `beforeLoad`; with TanStack Query the loader only warms the cache
     (`TSR-LOAD-14` to `-16`).
4. **Apply the rules below.** Open the section of
   [examples](references/examples.md) that matches the change (plugin,
   router and context, guard, login, list with search and loader, component
   outside the route file, detail, form, tests) and follow its shape. A
   change to a route's path or to the route tree is a file rename
   (`TSR-FILE-05`, `TSR-ROUTE-01`). A departure the project requires goes
   under `Open` with its reason.
5. **Tests.** Each guard has a test that the protected route redirects without
   credentials before its loader runs; each search schema a test with a
   missing and a malformed value; a post-login destination a test with an
   external URL (`TSR-SEARCH-16`).
6. **Prove it.**

   | Check | Passes when |
   | --- | --- |
   | the dev server or `vite build` regenerates `routeTree.gen.ts` | it matches the files; no hand edit in the diff |
   | `scripts.typecheck`, else `bunx tsc --noEmit` | exit 0: every `to`, `params` and `search` resolves |
   | the changed test files, one by one | exit 0 |

   Cannot run: `Not run`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails
silently, only with real data or only under load), the rule, and why. The IDs
missing from a series were removed in 2.0.0; each is listed in
[TanStack Router](../../docs/stack/typescript/tanstack-router.md) § 7.

### Routes and files (`TSR-ROUTE-*`, `TSR-FILE-*`)

- **`TSR-ROUTE-01`** trap. Never write or fix the path inside `createFileRoute('…')` by hand; rename the file. Why: the generator writes it from the file name and overwrites the edit.
- **`TSR-ROUTE-04`** trap. A route with children that must show content at its own URL has an index route (`posts.index.tsx`). Why: without it `/posts` renders the layout with an empty `<Outlet />`.
- **`TSR-ROUTE-09`** trap. Every route with children renders `<Outlet />`. Why: without it the URL matches and the loader runs, but the child never appears, with no error.
- **`TSR-ROUTE-10`** trap. A pathless layout (`_name`) never holds a dynamic segment in its own name; a dynamic layout is `$id/route.tsx`. Why: a pathless route matches no segment, so the param is never captured.
- **`TSR-ROUTE-12`** trap. A route group `(name)/` is never used for a shared layout or shared data; that is a pathless layout. Why: a group adds no node to the tree.
- **`TSR-ROUTE-13`** trap. A helper file inside `routesDirectory` starts with the ignore prefix (`-`, unless configured). Why: otherwise it becomes a route.
- **`TSR-FILE-02`** trap. Read the project's `routeToken`, `indexToken`, `routeFilePrefix` and `routeFileIgnorePrefix` before naming a file. Why: they change the grammar, so `index.tsx` is not always the index route.
- **`TSR-FILE-03`** trap. `tanstackRouter()` comes before `@vitejs/plugin-react` in `plugins`. Why: otherwise the router transform, code splitting included, does not run on the React plugin's output.
- **`TSR-FILE-04`** decision. Never `disableTypes: true` in a TypeScript project: it removes the generated route types this router is chosen for.
- **`TSR-FILE-05`** trap. Never edit `routeTree.gen.ts`; change the file names. Why: it is rewritten on every dev and build run.

### The tree and matching (`TSR-TREE-*`, `TSR-MATCH-*`, `TSR-VIRTUAL-*`)

- **`TSR-TREE-01`** decision. Nest routes by shared layout, data and context, not by path likeness; a route that shares the prefix but not the layout leaves it with the `_` suffix (`posts_.$postId.edit.tsx`). Why: every child inherits the parent's loader and UI.
- **`TSR-TREE-02`** trap. One route, one file: never both `posts.index.tsx` and `posts/index.tsx`; one style per subtree. Why: two definitions of one route leave the generator to choose.
- **`TSR-TREE-03`** trap. A shared layout in a folder comes from `route.tsx` (or the flat sibling `settings.tsx`). Why: a folder alone adds only a path segment, so the shared header never shows.
- **`TSR-TREE-04`** decision. Code-based routing enters a new project only with a recorded decision; when the file convention does not fit, virtual file routes keep the generated types.
- **`TSR-TREE-07`** trap. A code-based index route is `path: '/'`. Why: `id: 'index'` makes a pathless layout instead.
- **`TSR-MATCH-02`** decision. A static route beside a dynamic one needs no workaround (manual order, artificial prefix, an `if` in the dynamic component): the router sorts by specificity (index, static, dynamic, splat), never by declaration order. Write `blog.new.tsx`.
- **`TSR-MATCH-03`** decision. A splat route is the fallback, never a dispatcher that routes a set of URLs by hand in its component. Why: those URLs lose their own loader, typed params and code splitting.
- **`TSR-MATCH-04`** trap. Never count on an optional param (`{-$category}`) beating a static segment. Why: optional params rank below exact matches.
- **`TSR-VIRTUAL-01`** decision. Virtual file routes enter only when the file convention cannot be adopted: an existing structure, a conflicting house convention, or a bundler without the plugin.
- **`TSR-VIRTUAL-03`** trap. `layout()` never stands for a node that must add a URL segment; that is `route()`. Why: a layout adds no segment, so its children land one level up.
- **`TSR-VIRTUAL-04`** trap. When `physical()` merges a folder at the current level, its paths never collide with sibling virtual routes.
- **`TSR-VIRTUAL-06`** decision. `virtualRouteConfig` is declared in one place, the plugin option or `tsr.config.json`, never both.

### Navigation (`TSR-NAV-*`)

- **`TSR-NAV-01`** trap. `to` is never an interpolated string (`` `/posts/${id}` ``): path params go in `params`, query in `search`, fragment in `hash`. Why: interpolation turns `to` into `string`, so a wrong destination stops being a type error.
- **`TSR-NAV-02`** decision. What the user clicks to change route is a `<Link>`; `navigate()` only when the destination exists after an effect (a mutation's id, a login, a timeout). Why: a button with `navigate` loses the href, new tab, the link role and preload.
- **`TSR-NAV-03`** trap. A relative `to` (`.`, `..`, `../x`) declares `from`. Why: without it the origin is `/`, not the current route.
- **`TSR-NAV-04`** decision. `from` comes from `Route.fullPath`, or one route-id constant per file, never a literal repeated in JSX. Why: a renamed route updates in one place.
- **`TSR-NAV-05`** trap. In an SSR app `hash` never decides markup, conditional rendering or active state. Why: the server never receives the fragment, so hydration mismatches.
- **`TSR-NAV-07`** trap. `preload="render"` never goes on links of an unbounded list. Why: preload runs the target's loader, once per mounted link.
- **`TSR-NAV-09`** decision. A navigation that consumes the current route (after login, after a wizard's submit, out of an intermediate route) uses `replace: true`, so back does not return to a consumed state.
- **`TSR-NAV-10`** trap. `redirect()` is thrown (`throw redirect(...)`) or receives `throw: true`. Why: a bare call creates an object and discards it.
- **`TSR-NAV-11`** trap. A `try/catch` around code that may redirect re-throws when `isRedirect(error)`. Why: otherwise the redirect becomes a handled error and navigation never happens.
- **`TSR-NAV-13`** trap. Never read `router.state` in render to derive UI; use `useRouterState`, `useMatch` or `useMatches`. Why: `router.state` is current but not reactive, so the component does not re-render.
- **`TSR-NAV-14`** trap. A route check in an event handler or an effect's dependencies uses `router.matchRoute`, not the function from `useMatchRoute`. Why: the latter changes identity on every router state change.
- **`TSR-NAV-15`** decision. A form with unsaved changes blocks both channels: in-app navigation (`useBlocker` with `shouldBlockFn`) and leaving the document (`enableBeforeUnload`); the flow's own navigation after saving passes `ignoreBlocker: true`.
- **`TSR-NAV-17`** trap. A route mask never hides sensitive data from the URL. Why: a shared link opens the real, unmasked route.
- **`TSR-NAV-18`** trap. A navigation object declared outside JSX (a menu, a constant, config) goes through `linkOptions`. Why: otherwise its destination is checked only at the spread, or never.
- **`TSR-NAV-19`** trap. An app that scrolls inside an element, not the window, names it in `scrollToTopSelectors`, and turns on `scrollRestoration`. Why: by default only the window goes to the top, so a new route opens in the middle, and back loses the place.
- **`TSR-NAV-20`** trap. Each route a person can open gives its own `title` in `head`, the root renders `<HeadContent />`, and `index.html` has no `<title>`. Why: without them the tab, the history and a screen reader say the same name for every route.

### Search params (`TSR-SEARCH-*`)

- **`TSR-SEARCH-01`** decision. A route that reads a search param declares `validateSearch`, where the state's scope begins: on a route, its subtree; on the root, the app. Why: search is raw user text; without a schema there is no type, default or shape.
- **`TSR-SEARCH-02`** decision. Inside a route, search is read with `useSearch` (or `getRouteApi(id).useSearch`), never `window.location.search`, `URLSearchParams` or another library's hook.
- **`TSR-SEARCH-03`** trap. Every key of the search schema defines what happens when it is missing and when it is malformed (`.catch()`, `.default()` or an explicit fallback). Why: `?page=banana` otherwise reaches a component as `NaN`.
- **`TSR-SEARCH-04`** decision. `.catch()` where a malformed value should fall back quietly (a list filter); `.default()` only covers absence, so a malformed value reaches the route's error screen (a resource id, a form mode).
- **`TSR-SEARCH-05`** trap. With Zod 3, `.catch()` in a search schema always comes with `fallback()` from `@tanstack/zod-adapter`. Why: plain `.catch()` types every key as `unknown`, and misuse stops being a type error.
- **`TSR-SEARCH-07`** trap. Updating one key uses the function form with a spread (`search: (prev) => ({ ...prev, page })`). Why: an object, or a function without the spread, replaces the whole search and drops the other filters.
- **`TSR-SEARCH-08`** decision. A component reused across routes navigates with `to="."` and the function form, never a hand-written route path.
- **`TSR-SEARCH-10`** decision. Tokens, credentials, session ids and personal data never go in a search param: the URL reaches history, server logs, `Referer` and shared links.
- **`TSR-SEARCH-11`** decision. `retainSearchParams` or `stripSearchParams` for a key is declared on the route that validates that key.
- **`TSR-SEARCH-12`** trap. The values given to `stripSearchParams({...})` are exactly the schema's defaults. Why: when they drift, the old default appears in the URL as if the user chose it.
- **`TSR-SEARCH-14`** decision. `parseSearch` and `stringifySearch` are chosen once, in `createRouter`, before the app is public: shared links, bookmarks and emails keep the old format.
- **`TSR-SEARCH-15`** trap. Never Base64 user input into the URL, and never `atob`/`btoa` as the encoder; use the docs' safe utilities. Why: Base64 can collide with URL deserialization, and `atob`/`btoa` break on non-UTF-8 text.
- **`TSR-SEARCH-16`** trap. A search param used as a navigation destination (the post-login `redirect`) is validated as an internal path (starts with `/`, not with `//`) and falls back to a fixed route when missing or refused (`.catch('/')`). Why: otherwise `/login?redirect=https://evil.example` is an open redirect.

### Data loading (`TSR-LOAD-*`)

- **`TSR-LOAD-02`** trap. A loader that calls `fetch` or an HTTP client itself passes `abortController.signal`. Why: otherwise a superseded navigation's request keeps running. A loader that delegates to Query leaves the signal to the `queryFn` (`TSQ-SSR-10`).
- **`TSR-LOAD-03`** trap. `loaderDeps` returns only the search params the loader reads, never the whole `search`. Why: any unrelated param (`?tab=`) then reloads the data.
- **`TSR-LOAD-04`** trap. A search param the loader reads is declared in `loaderDeps`; the loader never reads `location.search`. Why: the loader cache is keyed by path and deps, so the wrong data is served from cache.
- **`TSR-LOAD-05`** trap. `beforeLoad` holds only context, guard and redirect; screen data is fetched in `loader`. Why: `beforeLoad` runs in series, top-down, and blocks the parallel loaders.
- **`TSR-LOAD-06`** trap. An access guard is `throw redirect(...)` in `beforeLoad`, never `navigate()` in a component or effect. Why: by then the protected loader has already run and its data has reached the client.
- **`TSR-LOAD-07`** trap. A component outside the route file reads loader data, params and search through `getRouteApi('<id>')`, never by importing `Route` back, and never `useParams()` without `from`. Why: the import makes a cycle, and a hook without `from` is not typed for that route.
- **`TSR-LOAD-08`** trap. When `pendingMs` goes below its default, `pendingMinMs` stays above `0`. Why: otherwise the pending screen flashes on every fast navigation.
- **`TSR-LOAD-09`** decision. A route with a `loader` has its own `errorComponent`, or the router sets `defaultErrorComponent`.
- **`TSR-LOAD-10`** trap. Recovery from a loader error calls `router.invalidate()`, not only the error component's `reset`. Why: `reset` re-renders without re-running the loader.
- **`TSR-LOAD-11`** trap. `notFoundComponent` never goes on a leaf route; it goes on the parent. Why: a leaf renders no `<Outlet />`, so the component never shows.
- **`TSR-LOAD-12`** trap. `beforeLoad` has no observable side effect (analytics, a store write). Why: it runs on hover preload, without any navigation.
- **`TSR-LOAD-13`** trap. A mutation that changes data served by a native loader (no Query) calls `router.invalidate()`. Why: otherwise the loader cache serves the old data.
- **`TSR-LOAD-14`** trap. With TanStack Query in the loader, the router is created with `defaultPreloadStaleTime: 0`. Why: otherwise the router keeps a preload fresh for 30 s and never calls the loader, so Query's `staleTime` is never consulted and data stays stale after a mutation.
- **`TSR-LOAD-15`** trap. Loader and component use the same `queryOptions` object (`TSQ-BASE-09`), never two built separately. Why: two keys (`['posts']` and `['posts', {}]`) mean the loader warms an entry the component never reads, and the waterfall comes back silently.
- **`TSR-LOAD-16`** trap. The loader warms the Query cache with a read that respects it: `ensureQueryData` (or `queryClient.query({ ...options, staleTime: 'static' })` where it is deprecated), or `prefetchQuery` when the route must not wait; never `fetchQuery`. Why: `fetchQuery` ignores the cache and refetches on every navigation.

### Context and code splitting (`TSR-CTX-*`, `TSR-SPLIT-*`)

- **`TSR-CTX-02`** trap. A router created with `context` has its root declared with `createRootRouteWithContext<T>()(...)` (two calls), never `createRootRoute()`. Why: otherwise `context` is untyped and its values are `any`.
- **`TSR-CTX-03`** decision. The root context type lists only what `createRouter` receives; what a `beforeLoad` returns is inferred, never declared there.
- **`TSR-CTX-04`** decision. `beforeLoad` returns only what it adds, never `{ ...context, x }`: the router merges it into the parent's.
- **`TSR-CTX-05`** trap. A value from a hook (auth, i18n) enters through `<RouterProvider context={...}>`, and the `queryClient` through `createRouter`'s `context`; `beforeLoad` and `loader` never read a module singleton. Why: in SSR a singleton shares one user's state with another.
- **`TSR-CTX-06`** trap. A context value declared as a placeholder in `createRouter` (`auth: undefined!`) is passed on `<RouterProvider>`. Why: the `!` removes the type check, so a missing value breaks the guard only at run time.
- **`TSR-CTX-07`** decision. A route guard never replaces authorization on the server: the endpoint refuses on its own.
- **`TSR-CTX-08`** trap. A change of a context value (login, logout, tenant switch) is followed by `router.invalidate()`. Why: matched routes keep the old context and guards do not run again, so the protected screen stays after logout.
- **`TSR-SPLIT-01`** trap. `loader`, `beforeLoad`, `validateSearch`, param parsing and context stay in the critical route file, never in a `.lazy.tsx`. Why: the router needs them before render, before the chunk exists.
- **`TSR-SPLIT-02`** trap. A `.lazy.tsx` exports only `component`, `errorComponent`, `pendingComponent` and `notFoundComponent`: `createLazyFileRoute` takes only these four, and everything else is critical (`TSR-SPLIT-01`).
- **`TSR-SPLIT-06`** decision. The `loader` never goes in a chunk of its own, through `codeSplittingOptions` or `lazyFn`; grouping it with `component` is allowed. Why: the chunk must download before the data can start, which also defeats hover preload.
- **`TSR-SPLIT-07`** trap. Code-based routes split with `createLazyRoute` and `.lazy(() => import(...).then((d) => d.Route))`. Why: `autoCodeSplitting` works only with file-based routing and does nothing here.
- **`TSR-SPLIT-08`** trap. With `autoCodeSplitting`, a route file exports only `Route`; its component, loader and error, pending and not-found screens are never exported. Why: an exported one goes into the main bundle, with no warning, so the route is no longer split.

## Report

```text
tanstack-router write: <scope>: <n> files; @tanstack/react-router <version>; file-based | virtual | code-based
Routes: <path> — <file> — loader <yes|no>, search <keys | none>, guard <yes|no>
Changed: <file:line> — <what> (<ID>)
Checks: <command> → <result>; Not run: <check, why>
Open: <questions; project rules that differ; files for tanstack-query or zod>
```
