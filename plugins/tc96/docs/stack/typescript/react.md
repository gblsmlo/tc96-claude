---
title: React
kind: guide
description: "What React is, what it owns in a project, how a React client is set up, which version the rules target and where its API and its rules are. Read before adding React to a project or deciding which skill owns a React change; the rules themselves are in the skills react, react-performance and react-form."
version: 1.0.0
origin: tc96-claude
local-changes: []
aliases:
  - react
  - react-dom
  - React Compiler
  - React Hook Form
docs: https://react.dev/reference/react
mcp: none
---

# React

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

React is a rendering library. A component is a pure function of its props,
state and context that returns the UI; React renders it, compares the result
with the previous one and commits only the difference to the DOM. State is a
snapshot of one render, a `set` call schedules the next render, and an Effect
runs after the commit to keep the component in sync with a system outside
React.

## 2. Responsibility

What React owns in a project:

- The component tree: how the UI is described, composed and rendered, and
  where each piece of client state lives.
- Hooks: state, refs, context, Effects, and the custom hooks built on them.
- Async rendering: Suspense, Error Boundaries, `use`, transitions and
  Actions (`<form action>`, `useActionState`, `useOptimistic`).
- The entry point where the tree meets the DOM (`createRoot`) or the HTML
  (`react-dom/server`, `hydrateRoot`).

What React does not own:

- Remote data, its cache and its freshness:
  [TanStack Query](tanstack-query.md).
- Routes, navigation and state that belongs in the URL:
  [TanStack Router](tanstack-router.md).
- The shape of data at a boundary (a form's input, an API's response): the
  schema ([Zod](zod.md), [Schema First](../../foundations/schema-first.md)).
- How a client's feature folders are exposed and imported:
  [React feature folder](../react/react-feature-folder.md) (`REACT-ARCH-*`).
- Styling and the UI kit.

## 3. Version line

The rules are written for React 19 (checked on `react` and `react-dom`
19.3.1, `@types/react` 19.3.4, 2026-12-20).

- React 19 added Actions (`useActionState`, `useFormStatus`,
  `useOptimistic`, `<form action>`), the `use` API, `ref` as a prop (no
  `forwardRef` in new code) and `<Context>` as a provider.
- `useEffectEvent` and `<Activity>` are stable since 19.2.
- The React Compiler is stable since 1.0 (2025-10-07) and works with React 17
  onward. It memoizes components and hooks that follow the Rules of React;
  whether it is on decides whether hand-written `memo`, `useMemo` and
  `useCallback` belong in the code (the skill `react-performance`).
- React Hook Form, when a form needs it, is checked on 7.x with
  `@hookform/resolvers` and Zod 4 (the skill `react-form`).

## 4. Setup

- `bun add react react-dom` and `bun add -d @types/react @types/react-dom`,
  `react` and `react-dom` at the same version.
- `tsconfig.json`: `"jsx": "react-jsx"`, `"lib"` with `DOM` and
  `DOM.Iterable`, `strict`.
- Vite: `@vitejs/plugin-react`; with TanStack Router, the router plugin goes
  before it ([TanStack Router](tanstack-router.md) § 4).
- The entry point renders inside `<StrictMode>`:

  ```tsx
  import { StrictMode } from 'react'
  import { createRoot } from 'react-dom/client'
  import { App } from './app'

  const root = document.getElementById('root')
  if (!root) throw new Error('missing #root')

  createRoot(root).render(
    <StrictMode>
      <App />
    </StrictMode>,
  )
  ```

- Feature folders, aliases and barrels: [React feature folder](../react/react-feature-folder.md).

## 5. Where to look up the API

- The official docs:
  [API reference](https://react.dev/reference/react),
  [Hooks](https://react.dev/reference/react/hooks),
  [Rules of React](https://react.dev/reference/rules),
  [`react-dom/client`](https://react.dev/reference/react-dom/client),
  [Server Components](https://react.dev/reference/rsc/server-components),
  [Learn](https://react.dev/learn).
- React Hook Form: [get started](https://react-hook-form.com/get-started).
- `react.dev` serves the latest major only: check the installed version
  (`bun pm ls react`) and the signatures in the installed `.d.ts` files.

React has no MCP server of its own configured in this plugin (`mcp: none`).

## 6. Where the rules are

- The skill `react`: purity, the Rules of Hooks, Effects, state, refs,
  patterns, custom hooks, Suspense and async, Server Components and the DOM
  entry point (`REACT-PURE`, `REACT-CALL`, `REACT-HOOK`, `REACT-EFFECT`,
  `REACT-STATE`, `REACT-REF`, `REACT-PAT`, `REACT-UTIL`, `REACT-HK`,
  `REACT-ASYNC`, `REACT-RSC`, `REACT-DOM`).
- The skill `react-performance`: measurement, memoization and the compiler,
  concurrency and bundle size (`REACT-PERF`, `REACT-BUNDLE`, `REACT-BP`).
- The skill `react-form`: forms, Actions and React Hook Form (`REACT-FORM`,
  `REACT-FRM`, `RHF-BRIDGE`).
- The skill `react-review`: reviews and debugs React code read-only against
  the three above.
- [React feature folder](../react/react-feature-folder.md): `REACT-ARCH-*`.

## 7. Removed rules

Removed in 1.0.0: their mistakes fail loudly (a type error, a thrown error,
a build error), another rule already covers them, they describe
correct use of an API with no decision or silent trap, or they do not apply to
a Vite + TanStack Router client. `REACT-PAT-11` (a list key is the item's
identity) is new, from the unnumbered antipattern of the old patterns guide;
`REACT-PAT-12` (`&&` with a number) is the old `REACT-BP-22`.

### From the skill `react`

- `REACT-PURE-04` Values passed to a Hook are immutable: folded into
  `REACT-PURE-03`.
- `REACT-PURE-05` Values used in JSX are immutable: folded into
  `REACT-PURE-03`.
- `REACT-CALL-02` Hooks are not passed around as values: folded into
  `REACT-HOOK-01` (a Hook called through a value is a dynamic call).
- `REACT-HOOK-02` Hooks only from components or Hooks: outside a render React
  throws "Invalid hook call".
- `REACT-HOOK-03` `use` is the exception to the Rules of Hooks: describes the
  API; the exception is stated in `REACT-HOOK-01`.
- `REACT-HOOK-07` A custom Hook obeys `REACT-HOOK-01` inside: restates
  `REACT-HOOK-01`.
- `REACT-EFFECT-03` `eslint-disable` on `exhaustive-deps` is never the fix:
  folded into `REACT-EFFECT-02`, since the plugin's setup has no ESLint.
- `REACT-EFFECT-04` An Effect never derives state: an alias of `REACT-PAT-01`.
- `REACT-EFFECT-07` An Effect Event is not called in render nor passed along:
  React throws "A function wrapped in useEffectEvent can't be called during
  rendering", and the handler case is `REACT-HK-02`.
- `REACT-EFFECT-12` The Effect callback is never `async`: a type error in
  `@types/react` (an Effect returns a cleanup or nothing).
- `REACT-STATE-02` State is never mutated: an alias of `REACT-PURE-03`.
- `REACT-STATE-03` Derivable state is never created: an alias of
  `REACT-PAT-01`.
- `REACT-STATE-05` The reducer is pure: folded into `REACT-PURE-02`.
- `REACT-REF-05` `useImperativeHandle` justified by a smaller surface: folded
  into `REACT-REF-06`.
- `REACT-PAT-07` An expected error is not thrown to a boundary: an alias of
  `REACT-ASYNC-09`.
- `REACT-PAT-08` `'use client'` as low as possible: an alias of
  `REACT-RSC-03`.
- `REACT-PAT-09` A server function validates its input: an alias of
  `REACT-RSC-06`.
- `REACT-UTIL-02` `useId` is never a list key: folded into `REACT-PAT-11`.
- `REACT-UTIL-03` `getSnapshot` returns a stable value: React warns "The
  result of getSnapshot should be cached" and stops with "Maximum update depth
  exceeded"; the cached snapshot is stated in `REACT-HK-05`.
- `REACT-UTIL-05` `getServerSnapshot` in an SSR app: React throws "Missing
  getServerSnapshot" on the server, and a browser API there throws a
  `ReferenceError`.
- `REACT-UTIL-06` `useDebugValue` only in shared Hooks: correct use of the
  API, left to react.dev.
- `REACT-UTIL-07` Costly `useDebugValue` formatting in the second argument:
  correct use of the API, left to react.dev.
- `REACT-ASYNC-03` `<Suspense>` around a fetch in `useEffect`: covered by
  `REACT-EFFECT-06`, whose reason names it.
- `REACT-ASYNC-07` `use` only inside a component or Hook: React throws outside
  a render.
- `REACT-RSC-01` A Server Component uses no state, Effects, handlers or
  browser APIs: the RSC bundler fails the build and asks for `'use client'`.
- `REACT-RSC-05` Props that cross the boundary are serializable: React throws
  when a function or class instance crosses.
- `REACT-RSC-07` Server Function arguments and return are serializable: React
  throws when it serializes them.

### From the skill `react-performance`

- `REACT-PERF-04` The computation inside `useMemo`/`useCallback` is pure:
  restates `REACT-PURE-01`.
- `REACT-BUNDLE-03` Only critical data blocks; the rest streams behind a
  boundary: folded into `REACT-BUNDLE-01`.
- `REACT-BP-02` Hoist static JSX to module level: no measurable cost outside a
  memoized child, and the React Compiler hoists it (`REACT-PERF-01`, `-02`).
- `REACT-BP-04` The parent passes the element, not a boolean: restates
  `REACT-PAT-04` (composition), owned by `react`.
- `REACT-BP-05` Compound components share state per instance: state ownership,
  not performance; a module store shared by instances is a `react` concern
  (`REACT-PAT-02`, `REACT-STATE-07`, `-08`).
- `REACT-BP-08` Start early, await late: folded into `REACT-BP-07`.
- `REACT-BP-09` Await inside the branch, cheap check first: folded into
  `REACT-BP-07`.
- `REACT-BP-10` No request data in module-level state on the server: server
  code (Elysia); the client side is `TSQ-SSR-04`.
- `REACT-BP-11` Static I/O read once at module level on the server: server
  code (Elysia), not React.
- `REACT-BP-12` A bounded cross-request cache keyed per user: server code
  (Elysia), not React.
- `REACT-BP-13` Per-item external calls in parallel with bounded concurrency:
  server code (Elysia); database reads are `DRZ-QUERY-*`.
- `REACT-BP-14` Deduplicate requests by key; never cache remote data by hand:
  what `tanstack-query` does by `queryKey`, and `REACT-PAT-03`.
- `REACT-BP-15` One shared listener for a global event: restates `REACT-HK-05`
  (external sources through `useSyncExternalStore`); the re-render cost is
  `REACT-BP-01`.
- `REACT-BP-17` Persisted storage is versioned and minimal: not performance;
  no React skill applies it.
- `REACT-BP-18` Read `localStorage` once and hold it in memory: a hot-path
  micro-optimization; a measurement names it (`REACT-PERF-01`).
- `REACT-BP-21` Split a computation with independent dependencies: a hot-path
  micro-optimization, done by the React Compiler and gated by `REACT-PERF-01`.
- `REACT-BP-22` `count && <X />` renders `0`: not about performance; moved to
  `REACT-PAT-12` in the skill `react`.
- `REACT-BP-24` Animate a wrapper, never the `<svg>`: a browser practice, not
  verified against any source, with no decision.
- `REACT-BP-25` Reduce SVG path precision: evidence-only micro-optimization,
  not verified.
- `REACT-BP-26` `Map` instead of `find` in a hot loop: correct JavaScript; a
  profile names the loop (`REACT-PERF-01`).
- `REACT-BP-27` `Set` instead of `includes` in a hot loop: correct JavaScript;
  a profile names the loop (`REACT-PERF-01`).
- `REACT-BP-28` One pass instead of chained `filter`/`map`: correct
  JavaScript; a profile names the loop (`REACT-PERF-01`).
- `REACT-BP-29` One loop instead of a sort for min or max: correct JavaScript;
  a profile names the loop (`REACT-PERF-01`).
- `REACT-BP-30` Hoist a constant `RegExp`: correct JavaScript, gated by
  `REACT-PERF-01`.
- `REACT-BP-31` A cheap check before the expensive comparison: correct
  JavaScript, gated by `REACT-PERF-01`.
- `REACT-BP-32` Batch DOM reads, then writes: gated by `REACT-PERF-01`; React
  owns the DOM writes of a component.
- `REACT-BP-33` Non-critical work in `requestIdleCallback`: the case that
  matters, third-party scripts, is `REACT-BUNDLE-06`.
- `REACT-BP-34` Shared state moves into a provider at the closest common
  ancestor: restates `REACT-PAT-02`, owned by `react`.

### From the skill `react-form`

- `REACT-FORM-01` No `e.preventDefault()` with `<form action>`: the action
  then never runs, which shows on the first submit; the silent case, two
  owners on one form, is `RHF-BRIDGE-01`.
- `REACT-FORM-06` Call the `useOptimistic` setter inside an Action or
  Transition: React logs an error and the optimistic state reverts at once, so
  it fails on the first try.
- `REACT-FORM-08` A server function revalidates and authorizes: an alias of
  `REACT-RSC-06`.
- `REACT-FRM-01` One owner of the pending state, read by every part through a
  provider: restates `REACT-PAT-02` for forms; the controls it protects are in
  `REACT-FRM-03`.
- `REACT-FRM-02` Read the form's data before the first `await`: after it
  `event.currentTarget` is `null` and `new FormData(null)` throws a
  `TypeError` on every submit.

## 8. Sources

- [React API reference](https://react.dev/reference/react)
- [Rules of React](https://react.dev/reference/rules)
- [You Might Not Need an Effect](https://react.dev/learn/you-might-not-need-an-effect)
- [React Compiler](https://react.dev/learn/react-compiler)
- [React Hook Form](https://react-hook-form.com/get-started)
