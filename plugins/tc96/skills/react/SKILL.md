---
name: react
description: 'Writes or fixes React 19 components and hooks (purity, keys, where state lives, effects that synchronize and the ones that should not exist, useEffectEvent, refs and ref as a prop, custom hooks, useSyncExternalStore, Suspense with Error Boundaries and use(), lazy, transitions, Server Components and the use client / use server boundary, createRoot, hydrateRoot, StrictMode, SSR streaming), against the REACT-* rules it holds. Use whenever a change or bug is in component or hook code, even if React is not named: a list row that keeps the wrong state after a delete, a value that lags one render, an effect that loops or fires twice, a chat that reconnects on every theme change, a form that keeps the old user''s text, a skeleton that flashes on every tab switch, a hydration mismatch, a page that ships the whole tree to the client. Not for a review (react-review), memo, compiler or bundle size (react-performance), forms and actions (react-form), server data (tanstack-query) or routes (tanstack-router).'
version: 1.0.0
defines: [REACT-PURE, REACT-CALL, REACT-HOOK, REACT-EFFECT, REACT-STATE, REACT-REF, REACT-PAT, REACT-UTIL, REACT-HK, REACT-ASYNC, REACT-RSC, REACT-DOM]
rules:
  - REACT-PERF@^1
  - REACT-ARCH@^1
  - TSQ-SSR@^1
---

# react

Write or fix React 19 components and hooks. The rules are below; the API
comes from [react.dev](https://react.dev/reference/react); the setup and the
version line are in [React](../../docs/stack/typescript/react.md) §§ 3 and 4.
The code that applies the rules is in [examples](references/examples.md).

## Stops and hand-overs

| Case | Do |
| --- | --- |
| `react` below 19 | Stop: ref as a prop, `<Context value>`, `use` and ref cleanup do not exist; `useEffectEvent` needs 19.2. Ask before upgrading. |
| Review, audit, "why does this re-render", "is this hook right" with no change asked | The skill `react-review`. |
| `memo`, `useMemo`, `useCallback` by measurement, the React Compiler, bundle size, code splitting by size, profiling | The skill `react-performance` (`REACT-PERF-01`, `REACT-PERF-02`). |
| A form, `<form action>`, `useActionState`, `useFormStatus`, `useOptimistic`, React Hook Form | The skill `react-form`; a component around the form stays here. |
| Data from a server: a query, a mutation, its cache, a suspense query | The skill `tanstack-query`; the boundary around it stays here. |
| A route, a loader, search params, navigation | The skill `tanstack-router`; state that belongs in the URL goes there (`REACT-PAT-10`). |
| A schema, the parse in a server function | The skill `zod`; the check that it runs stays here (`REACT-RSC-06`). |
| Which folder a component or hook goes in, imports between features | `REACT-ARCH-*` in [React feature folder](../../docs/stack/react/react-feature-folder.md). |
| A package to install or a version to change | Ask first. |

## Steps

1. **Version and project rules.** Read the installed `react`, `react-dom` and
   `@types/react` (`bun pm ls`, else the lockfile), whether the React Compiler
   is on (`babel-plugin-react-compiler` or the bundler's option), and whether
   the app renders on the server (`hydrateRoot`, a framework with RSC). A
   project file with `defines:` for a `REACT-*` prefix of this skill
   (`grep -rlE "^defines:.*REACT-" docs`) wins over this skill; say so under
   `Open`.
2. **Scope.** The component or hook asked for, its parent (who owns the state
   it reads), every consumer of a hook or context it changes, and their tests.
   List the state the change adds, and for each, the source it could be
   derived from.
3. **Decide before writing.**
   - Where each value lives: derived during render, local state, the closest
     common owner, the URL, Context for rare writes, an external store, or a
     query (`REACT-PAT-01` to `-03`, `-10`; `REACT-STATE-08`).
   - Where each side effect runs: the event handler that causes it, an Effect
     only for a system outside React, nowhere when the value is derivable
     (`REACT-PURE-02`, `REACT-EFFECT-05`).
   - Where waiting and failure stop: one Suspense and one Error Boundary per
     region or feature (`REACT-ASYNC-01`, `-08`; `REACT-PAT-06`).
   - With RSC: what renders on the server and the lowest component that needs
     the client (`REACT-RSC-02`, `-03`).
4. **Apply the rules below.** Open the section of
   [examples](references/examples.md) that matches the change (purity and
   keys, ownership and reset, an Effect, an external store, a custom hook and
   a context, refs, a reducer, Suspense and Error Boundary, server components,
   entrypoints, tests) and follow its shape. A departure the project requires
   goes under `Open` with its reason.
5. **Tests.** Each change has a behavior test with Testing Library: a list
   test that reorders or removes and checks row state, an Effect test that
   unmounts (and renders under `<StrictMode>`) and checks the outside system is
   released, a Suspense test for the fallback, the content and a failure with
   its retry, a hydration test with `onRecoverableError` when the app renders
   on the server. A suspending render or event runs inside an awaited `act`.
6. **Prove it.**

   | Check | Passes when |
   | --- | --- |
   | the changed test files, one by one (`bun test ./<path>.test.tsx`, or the project's runner) | exit 0 |
   | `scripts.typecheck`, else `bunx tsc --noEmit` | exit 0 |
   | `scripts.lint`, when the project has one | exit 0 |

   Cannot run: `Not run`.

## Rules

Each rule: the kind (a project **decision**, or a **trap** that fails
silently, only with real data or only under load), the rule, and why.

### Purity (`REACT-PURE-*`)

- **`REACT-PURE-01`** trap. Render returns the same output for the same props, state and context: no `Date.now()`, `Math.random()`, `new Date()` or unguarded `window` read in the render body; time and randomness come from state or from the server. Why: React may render a component twice or throw a render away, and a server render that differs from the client's breaks hydration.
- **`REACT-PURE-02`** trap. No side effect in render, in a reducer or in a state initializer or updater: a request, a write, a log or a subscription goes in the event handler that causes it, or in an Effect when it synchronizes with something outside React. The only exceptions are the preload APIs of `react-dom` and `await` in a Server Component. Why: `<StrictMode>` and concurrent rendering run these functions more than once, so the effect repeats.
- **`REACT-PURE-03`** trap. Props, state, values passed to a Hook and values already used in JSX are never mutated: build a new object or array (`[...items, item]`, `toSorted`, `{ ...item, done: true }`). Mutating a value created in the same render and not yet shared is allowed. Why: React compares by identity, so a mutation changes the data and not the screen.

### Calls (`REACT-CALL-*`)

- **`REACT-CALL-01`** trap. A component is rendered as JSX (`<Header title="Profile" />`), never called as a function (`Header({ title })`). Why: the call makes its Hooks part of the caller, so it has no state of its own and breaks the Hook order at the first condition.

### Rules of Hooks and custom hooks (`REACT-HOOK-*`)

- **`REACT-HOOK-01`** trap. Hooks are called at the top level of a component or Hook, before any early return; never in a condition, loop, callback, or through a Hook passed as a value or picked at runtime. Only `use` may be called conditionally. Why: React matches each Hook to its state by call order, so a skipped call hands the next Hook the wrong state.
- **`REACT-HOOK-04`** decision. A custom Hook is named for what the feature needs (`useOnlineStatus`), not for its mechanism (`useEventListener`).
- **`REACT-HOOK-05`** decision. Logic that needs no state, Effect or other Hook is a plain function, not a Hook. Why: a function is testable without rendering and callable anywhere.
- **`REACT-HOOK-06`** decision. A custom Hook returns a small, explicit value; one that returns many unrelated fields is hiding a component or two Hooks.

### Effects (`REACT-EFFECT-*`)

- **`REACT-EFFECT-01`** trap. An Effect that opens a subscription, connection, timer, listener or request returns a cleanup that undoes exactly that setup. Why: cleanup runs before every re-run and on unmount; without it connections pile up and a late response writes over a newer one. `<StrictMode>` runs setup, cleanup and setup in development to show it.
- **`REACT-EFFECT-02`** trap. The dependency array lists every reactive value the Effect reads (props, state, context and what is computed from them). To drop one, stop reading it: move it inside the Effect, use the updater form, an Effect Event (`REACT-EFFECT-09`), or compute it during render; never leave it out. Why: React does not check the array, so a missing value makes the Effect act on stale data with no error.
- **`REACT-EFFECT-05`** decision. Logic that answers a specific interaction (a click, a submit, notifying the parent of a change) runs in that event handler, never in an Effect that watches state. Why: the Effect also fires on mount, on remount and on every other path that sets that state.
- **`REACT-EFFECT-06`** trap. No `fetch` in `useEffect` in new code: server data goes through `tanstack-query`. Only where the project records that it has no data library, or for a one-off call no one else reads (telemetry, a health check), the Effect ignores or aborts the stale request in its cleanup. Why: an earlier response can arrive after a later one and overwrite it, and a `<Suspense>` around such a component never shows its fallback.
- **`REACT-EFFECT-08`** trap. An Effect Event never goes into the dependency array. Why: its identity changes every render, so the Effect re-synchronizes on every render with no error.
- **`REACT-EFFECT-09`** decision. `useEffectEvent` wraps only logic that an Effect fires and that must read the latest props without re-synchronizing; never to drop a dependency the Effect really reacts to.
- **`REACT-EFFECT-10`** decision. `useLayoutEffect` only to measure layout and adjust before paint; everything else is `useEffect`. Why: it blocks paint.
- **`REACT-EFFECT-11`** decision. `useInsertionEffect` never appears in application code; it is for CSS-in-JS libraries.

### State (`REACT-STATE-*`)

- **`REACT-STATE-01`** trap. When the next state depends on the previous one, use the updater form (`setCount((c) => c + 1)`). Why: `count` is a snapshot of this render, so two calls with `count + 1` add one.
- **`REACT-STATE-04`** trap. An expensive initial value is passed as a function (`useState(() => build(items))`), not as its result. Why: the result is computed on every render and thrown away.
- **`REACT-STATE-06`** decision. States that cannot coexist (loading, error, done) are one discriminated union in a reducer or one state, never parallel booleans. Why: contradictory combinations stop being representable and TypeScript checks every case.
- **`REACT-STATE-07`** trap. A context `value` built during render (an object or functions) is stabilized with `useMemo`, or left to the React Compiler when it is on. This is an exception to `REACT-PERF-01`: it needs no measurement. Why: a new identity re-renders every consumer on every render of the provider.
- **`REACT-STATE-08`** decision. Context carries values written rarely (theme, session, locale); state written often (a draft per keystroke shared widely, a cursor, a timer) goes in an external store read with `useSyncExternalStore` or a selector. Why: every consumer re-renders on every write.

### Refs and the DOM (`REACT-REF-*`)

- **`REACT-REF-01`** trap. `ref.current` is never read or written during render, only in handlers and Effects (lazy initialization on the first render excepted). Why: a ref does not trigger a render, so the screen shows a value from another render.
- **`REACT-REF-02`** trap. A value the screen shows is state, never a ref. Why: changing a ref does not re-render.
- **`REACT-REF-03`** decision. New code never uses `forwardRef`: `ref` is a prop (`ComponentPropsWithRef<'input'>`).
- **`REACT-REF-04`** decision. A ref callback that starts an observer or listener returns its cleanup, and is a stable function (module scope or memoized). Why: the call with `null` on detach is compatibility on its way out, and a new function each render detaches and attaches again.
- **`REACT-REF-06`** decision. `useImperativeHandle` only to expose a surface deliberately smaller than the DOM node; never for what props express (`setValue`, `reset`). Why: it builds a second source of truth outside the one-way flow.
- **`REACT-REF-07`** trap. A dialog or popover rendered with `createPortal` keeps focus inside, closes on `Esc`, has `role` and `aria-modal`, and returns focus on close; prefer an accessible primitive. Why: the portal moves the DOM node and none of that comes with it.
- **`REACT-REF-08`** decision. `flushSync` only to read the DOM right after an update (scroll to a new item); never to order state updates.

### Where state lives (`REACT-PAT-*`)

- **`REACT-PAT-01`** trap. A value derivable from props or state (a total, a filtered list, the selected item from its id) is computed during render, never kept as its own state or set from an Effect. Why: two sources of truth drift apart and the Effect costs an extra render with stale output.
- **`REACT-PAT-02`** decision. State lives in the closest common owner of the components that read it: not higher, not duplicated. Compute a value derived from it once, in that owner.
- **`REACT-PAT-03`** trap. Remote data is never kept in `useState` as its source of truth; it comes from `tanstack-query`. Why: the copy goes stale with no cache, dedupe or refetch.
- **`REACT-PAT-04`** decision. Content that varies is passed as `children` or a slot prop before a new boolean prop is added (`showFooter`, `hideHeader`).
- **`REACT-PAT-05`** decision. A component is extracted when it names a concept, repeats, isolates a behavior or lightens its parent; never only to shorten a file.
- **`REACT-PAT-06`** decision. Error Boundaries sit per feature or region, not only at the root. Why: one root boundary turns any error into a blank page.
- **`REACT-PAT-10`** decision. State that must survive a refresh, be shared by link or follow the back button (filter, tab, page, sort) lives in the URL, through `tanstack-router` search params, not in `useState`.
- **`REACT-PAT-11`** trap. A list `key` is the item's stable identity from the data (`item.id`); never the index of a list that reorders, filters or removes, never `useId`, `Math.random()` or a value built during render. Why: the row's state and DOM follow the key, so they stick to the wrong item.
- **`REACT-PAT-12`** trap. The left side of a `&&` in JSX is a boolean (`count > 0 && <Badge />`), never a number or a string that can be empty. Why: `0 && <Badge />` renders `0` on screen, with no error.

### Utility hooks (`REACT-UTIL-*`)

- **`REACT-UTIL-01`** trap. Ids for `htmlFor`, `aria-describedby` and `aria-labelledby` come from `useId` (one per component, with suffixes), never from a counter or `Math.random()`. Why: those differ between the server and the client render, which breaks hydration.
- **`REACT-UTIL-04`** trap. The `subscribe` passed to `useSyncExternalStore` keeps its identity: declared at module scope, or memoized from stable arguments. Why: a new function resubscribes on every render.

### Custom hooks and providers (`REACT-HK-*`)

- **`REACT-HK-01`** decision. A Hook or provider shared by several parts exposes one interface `{ state, actions, meta }`, and the parts depend only on it; the provider picks the implementation (`useState`, a store, server-synced state) and no part imports it.
- **`REACT-HK-02`** trap. A callback prop that a handler or async action calls later keeps its latest value in a ref written in an Effect (never during render, `REACT-REF-01`); `useEffectEvent` is only for logic an Effect fires. Why: an Effect Event is outside its contract when called from a handler, and a ref written in render breaks purity.
- **`REACT-HK-03`** decision. State that resets when an identity changes (another item, a new dialog session) resets through a `key` on the component that owns it (`<Editor key={item.id} />`), or by adjusting during render; never by an Effect that calls its setter when the prop changes. Why: the Effect shows one render with the old state first.
- **`REACT-HK-04`** decision. A custom Hook wraps each function it returns in `useCallback`, with every reactive value the function reads as a dependency; state it only updates is read through the updater form, so it is not a dependency. With the React Compiler on, new code leaves this to the compiler (`REACT-PERF-02`). Why: the caller passes these functions to memoized children and to Effects, where a new function every render re-renders or re-runs them (react.dev, `useCallback`, "Optimizing a custom Hook").
- **`REACT-HK-05`** trap. A Hook that reads an external source (a browser API, a module store) subscribes with `useSyncExternalStore`, never by copying the source into state from an Effect; `getSnapshot` returns a cached or primitive value. Why: the copy tears under concurrent rendering and lags one render.

### Suspense and async (`REACT-ASYNC-*`)

- **`REACT-ASYNC-01`** decision. Suspense boundaries sit per UI region, not only at the root. Why: one root boundary hides the whole page for one slow piece.
- **`REACT-ASYNC-02`** decision. A fallback takes about the space of the content it replaces. Why: layout shift when the content arrives.
- **`REACT-ASYNC-04`** trap. `lazy()` is called at module scope, never inside a component. Why: each render creates a new component type, which remounts the subtree and loses its state.
- **`REACT-ASYNC-05`** trap. Every `lazy` component has a `<Suspense>` ancestor close to it. Why: otherwise the nearest boundary is far up, or the root, and that whole region blanks while the chunk loads.
- **`REACT-ASYNC-06`** trap. The Promise passed to `use` is never created during the render of the component that reads it: it comes from a cache, a loader, a Server Component or a query. Why: each render makes a new Promise, which suspends again, forever.
- **`REACT-ASYNC-08`** trap. Every Suspense boundary over data has an Error Boundary around it. Why: a rejected read otherwise climbs to the root and blanks the page.
- **`REACT-ASYNC-09`** decision. An expected failure (not found, validation, forbidden, conflict) is state the component renders, never an exception thrown to a boundary; only the unexpected goes to the boundary. The same holds in Actions (`react-form`).
- **`REACT-ASYNC-10`** trap. An update that can suspend content already on screen (a tab, a navigation) runs in `startTransition`. Why: without it React replaces the visible content with the fallback.
- **`REACT-ASYNC-11`** decision. An Error Boundary offers a way out: a retry that clears the failed read (evict the cache entry, or `QueryErrorResetBoundary` for queries, `TSQ-SSR-03`) or `resetKeys` that reset it when the input changes.

### Server Components and directives (`REACT-RSC-*`)

- **`REACT-RSC-02`** decision. Data a Server Component needs is read in that Server Component, not passed to the client to fetch again.
- **`REACT-RSC-03`** trap. `'use client'` sits on the lowest module that needs state, Effects or handlers, never at the top of a page for convenience. Why: the directive moves that module and everything it imports into the client bundle.
- **`REACT-RSC-04`** trap. A Client Component never imports a Server Component; it receives server content as `children` or a prop. Why: the import turns the server module into client code with no error, or fails only when it touches a server API.
- **`REACT-RSC-06`** trap. Every Server Function (`'use server'`) authenticates, validates its input with a schema and authorizes, in the function itself. Why: it is a public HTTP endpoint that any client can call with any payload; client-side checks protect nothing.
- **`REACT-RSC-08`** trap. `cache` from `react` dedupes within one server render; it is never a cross-request cache. Why: the expected reuse silently never happens.
- **`REACT-RSC-09`** decision. What crosses to the client is a DTO with the fields it may see, built on the server; taint APIs are an extra layer, never the defense.
- **`REACT-RSC-10`** decision. Experimental React APIs (`experimental_*`, canary-only exports) never go into production.

### Entrypoints and rendering (`REACT-DOM-*`)

- **`REACT-DOM-01`** trap. HTML rendered on the server is attached with `hydrateRoot`, never `createRoot`. Why: `createRoot` throws the server HTML away and renders again, losing the benefit of SSR without an error.
- **`REACT-DOM-02`** decision. A hydration mismatch is fixed at its cause; `suppressHydrationWarning` only on a node whose difference is intended (a server timestamp).
- **`REACT-DOM-03`** trap. Render never branches on `typeof window` or other client-only state; render the same on both sides and change after mount in an Effect. Why: the server and client trees differ and React re-renders the client tree.
- **`REACT-DOM-04`** decision. On Node, SSR streams with `renderToPipeableStream`; `renderToReadableStream` is for Bun, Deno and edge runtimes.
- **`REACT-DOM-05`** decision. New code never uses `renderToString` or `renderToStaticMarkup` for pages; they do not stream Suspense content.
- **`REACT-DOM-06`** decision. `<StrictMode>` wraps the app and is never removed to stop a double run; the double run shows a missing cleanup or an impure render.
- **`REACT-DOM-07`** decision. `preload`, `preconnect` and `preinit` go only on a few resources very likely to be used next. Why: they compete for bandwidth with what the screen needs now.

## Report

```text
react write: <scope>: <n> files; react <version>, compiler <on|off>, SSR <yes|no>
State: <value> — lives in <owner | derived | URL | query>
Changed: <file:line> — <what> (<ID>)
Checks: <command> → <result>; Not run: <check, why>
Open: <questions; project rules that differ; files for react-form, react-performance, tanstack-query or tanstack-router>
```
