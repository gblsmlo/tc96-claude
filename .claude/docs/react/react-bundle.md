---
title: React - Bundle Size and Progressive Rendering
link: https://react.dev/reference/react/Suspense
tags:
  - react
  - bundle
  - suspense
  - agent-context
source: "Official React documentation — Suspense, lazy, use, startTransition; MDN — dynamic import()"
verified-at: 2026-11-30
---

# React — Bundle Size and Progressive Rendering

## Contents

- [1. Two questions](#1-two-questions)
- [2. Progressive rendering with Suspense](#2-progressive-rendering-with-suspense)
- [3. Bundle size](#3-bundle-size)
- [4. Precedence over TanStack](#4-precedence-over-tanstack)
- [5. Antipatterns](#5-antipatterns)

> `<Suspense>` · `use` · `lazy` · `import()` · `startTransition`
>
> Framework-free. No framework API appears here. Where a router or a query library owns the mechanics, the rule states the principle and ends with a **Bridge**; it never restates that library's rules.

Entry: [React.js](react-js.md) · Related: [React - Suspense and Async](react-suspense-and-async.md) · [React - Performance and Concurrency](react-performance-and-concurrency.md)

---

## 1. Two questions

- **Progressive rendering:** what does the user wait for before seeing the page? Only the shell and the critical data, never everything.
- **Bundle size:** what does the user download before it is needed? Only what the first screen uses, the rest when its feature is.

This note owns the placement of the boundary and the moment of loading. It does not own the Suspense API (`REACT-ASYNC-*`), re-render cost (`REACT-PERF-*`), or measurement ([React - Performance Measurement](react-performance-measurement.md)): bundle size is also measured before it is optimized.

Severity is fixed by this note: the Severity column of each table is the severity of the rule, and a review never reclassifies it.

---

## 2. Progressive rendering with Suspense

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BUNDLE-01` | A page **NEVER** `await`s all of its data at the root before rendering. The shell renders at once and each data region suspends independently. | blocking |
| `REACT-BUNDLE-02` | Each Suspense boundary **MUST** wrap one slow source; two sources of different speed **NEVER** share one boundary. | blocking |
| `REACT-BUNDLE-03` | Only data the first meaningful paint needs **MUST** block; everything else **MUST** stream in behind a boundary. | blocking |

### `REACT-BUNDLE-01` — never block the shell

Wrong — nothing paints until the slowest request finishes:

```tsx
async function Page() {
  const [user, feed, stats] = await Promise.all([getUser(), getFeed(), getStats()])
  return (
    <>
      <Header user={user} />
      <Feed items={feed} />
      <Stats data={stats} />
    </>
  )
}
```

Correct — start the promises, render the shell, let each region suspend:

```tsx
function Page() {
  const [feedPromise] = useState(() => getFeed())
  return (
    <>
      <Header />
      <Suspense fallback={<FeedSkeleton />}>
        <Feed promise={feedPromise} />
      </Suspense>
    </>
  )
}

function Feed({ promise }: { promise: Promise<Item[]> }) {
  const items = use(promise)
  return <List items={items} />
}
```

The Promise is created outside the render of the component that consumes it (`REACT-ASYNC-06`); here, in the parent that owns the lifetime. Each region needs the boundaries of `REACT-ASYNC-01`, a same-size fallback (`REACT-ASYNC-02`) and an Error Boundary (`REACT-ASYNC-08`).

> **Bridge:** in a routed app the promise is started by the route and read with `useSuspenseQuery`; see `tanstack-query` (prefetch without `await`) and § 4 for the loader.

### `REACT-BUNDLE-02` — one slow source per boundary

`REACT-ASYNC-01` says boundaries go per UI region. This rule adds the criterion: the region is the unit of independent data. A boundary around a fast and a slow source holds the fast one back.

Wrong — the header waits for the report:

```tsx
<Suspense fallback={<PageSkeleton />}>
  <Header />
  <SlowReport />
</Suspense>
```

Correct:

```tsx
<Header />
<Suspense fallback={<ReportSkeleton />}>
  <SlowReport />
</Suspense>
```

> **Bridge:** two suspense queries in one component run serially; `tanstack-query` (`TSQ-SSR-02`) turns them into sibling components or one parallel call.

### `REACT-BUNDLE-03` — critical against secondary

Critical data is what the first meaningful paint cannot show without. Everything else starts early and is consumed inside its own boundary.

Wrong — recommendations block the order summary:

```tsx
const order = await getOrder(id)
const recs = await getRecommendations(id)
return <Order order={order} recs={recs} />
```

Correct:

```tsx
const order = await getOrder(id)
const recsPromise = getRecommendations(id)
return (
  <>
    <Order order={order} />
    <Suspense fallback={<RecsSkeleton />}>
      <Recs promise={recsPromise} />
    </Suspense>
  </>
)
```

With server rendering the shell flushes first and the boundaries stream in (`REACT-DOM-04`, `REACT-DOM-05`; only when the project has SSR). In a client-only app the same boundaries give a progressive reveal. An update that may suspend already-visible content goes in a transition (`REACT-ASYNC-10`).

> **Bridge:** the loader keeps the critical data; see § 4. `tanstack-router` pending UI (`TSR-LOAD-08`) covers the route-level wait.

---

## 3. Bundle size

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BUNDLE-04` | A heavy component outside the first screen **MUST** load on demand with `lazy` inside a `<Suspense>`. | blocking |
| `REACT-BUNDLE-05` | A module used by one action **MUST** be imported with `import()` inside that action, not at the top of the file. | blocking |
| `REACT-BUNDLE-06` | A third-party script (analytics, chat, monitoring) **MUST** load after the first paint or when idle, **NEVER** in the critical path. | blocking |
| `REACT-BUNDLE-07` | The argument of `import()` **MUST** be statically analyzable; **NEVER** a template string built from a variable. | blocking |
| `REACT-BUNDLE-08` | A resource **MUST** be preloaded on intent (hover, focus) and only for a few likely targets. | blocking |
| `REACT-BUNDLE-09` | A heavy third-party package **MUST** be imported from its documented subpath when its entry pulls the whole library. This **NEVER** applies to a feature's own barrel. | blocking |

### `REACT-BUNDLE-04` — heavy components on demand

A heavy component is an editor, a chart, a map, a rich-text field: large, and not needed to paint the first screen. `lazy` is called at module scope (`REACT-ASYNC-04`) and has a `<Suspense>` ancestor (`REACT-ASYNC-05`).

Wrong:

```tsx
import { CodeEditor } from './code-editor'

function Settings({ editing }: { editing: boolean }) {
  return editing ? <CodeEditor /> : <Preview />
}
```

Correct:

```tsx
const CodeEditor = lazy(() => import('./code-editor'))

function Settings({ editing }: { editing: boolean }) {
  return editing ? (
    <Suspense fallback={<EditorSkeleton />}>
      <CodeEditor />
    </Suspense>
  ) : (
    <Preview />
  )
}
```

> **Bridge:** for whole routes, `tanstack-router` code splitting (`TSR-SPLIT-01`, `TSR-SPLIT-02`) and `autoCodeSplitting`; do not `lazy` a route component by hand.

### `REACT-BUNDLE-05` — import when the feature is used

Wrong — the PDF library ships with the page that merely has an export button:

```tsx
import { buildPdf } from './build-pdf'

async function onExport(data: Report) {
  download(await buildPdf(data))
}
```

Correct:

```tsx
async function onExport(data: Report) {
  const { buildPdf } = await import('./build-pdf')
  download(await buildPdf(data))
}
```

Show a pending state while the import runs; the first click pays the download.

> **Bridge:** `tanstack-router` for loading code per route; this rule is for code behind an action inside a route.

### `REACT-BUNDLE-06` — defer third-party scripts

Wrong — the SDK is initialised before the page can paint:

```tsx
import { initAnalytics } from 'analytics-sdk'

initAnalytics()
createRoot(root).render(<App />)
```

Correct:

```tsx
createRoot(root).render(<App />)

requestIdleCallback(async () => {
  const { initAnalytics } = await import('analytics-sdk')
  initAnalytics()
})
```

`requestIdleCallback` is missing in Safari: fall back to `setTimeout` after the `load` event.

> **Bridge:** none; this is not owned by a TanStack skill.

### `REACT-BUNDLE-07` — static import paths

A bundler can only split what it can read. A path assembled at runtime either bundles every candidate file or breaks.

Wrong:

```tsx
const mod = await import(`./locales/${lang}.ts`)
```

Correct — an explicit map of loaders:

```tsx
const loaders = {
  en: () => import('./locales/en'),
  pt: () => import('./locales/pt'),
} as const

const mod = await loaders[lang]()
```

> **Bridge:** none; the file-based router generates its own static map, which is why the route tree needs no manual loader table.

### `REACT-BUNDLE-08` — preload on intent

Start the download when the user shows intent, so the click finds the code ready. Only a few likely targets (`REACT-DOM-07`): preloading everything is the download this note exists to avoid.

Wrong — the chunk is requested after the click:

```tsx
<button onClick={() => setOpen(true)}>Edit</button>
```

Correct:

```tsx
const loadEditor = () => import('./code-editor')
const CodeEditor = lazy(loadEditor)

<button onPointerEnter={loadEditor} onFocus={loadEditor} onClick={() => setOpen(true)}>
  Edit
</button>
```

> **Bridge:** for links, `tanstack-router` `defaultPreload: 'intent'` does this per route; `TSR-NAV-07` bounds `preload="render"` in lists.

### `REACT-BUNDLE-09` — subpath imports for heavy packages

When a package's entry re-exports everything and the bundler cannot drop the unused parts, import the subpath its documentation lists. Check the package's own documentation: not every package needs it, and a wrong subpath breaks the build.

Wrong:

```tsx
import { format } from 'big-date-lib'
```

Correct, when the package documents it:

```tsx
import { format } from 'big-date-lib/format'
```

A feature's own `index.ts` is out of scope: `REACT-ARCH-02` keeps local barrels. A barrel is a problem here only when it belongs to a third-party package.

> **Bridge:** none; boundaries of local code belong to `react-structure`.

---

## 4. Precedence over TanStack

When a principle here collides with a TanStack rule, the TanStack rule wins.

| Principle here | TanStack rule | Resolution |
| --- | --- | --- |
| `REACT-BUNDLE-01`, `REACT-BUNDLE-03`: do not await at the root | `TSR-LOAD-01`: data for the first render comes from the `loader` | Critical data stays in the `loader`. Secondary data is not awaited there: it starts without `await` and is read in its own boundary. |
| `REACT-BUNDLE-04`: split heavy code | `TSR-SPLIT-01`, `TSR-SPLIT-02`, `TSR-SPLIT-06`: the `loader` stays in the critical file, `.lazy.tsx` holds only components, the `loader` is never isolated | Route code is split by `autoCodeSplitting` or `.lazy.tsx`. `lazy` by hand is for components inside a route. |
| `REACT-BUNDLE-08`: preload on intent | `TSR-NAV-07`: no `preload="render"` in unbounded lists | Links use the router's preload; the hand-written handler is for non-link triggers. |
| `REACT-BUNDLE-02`: boundary per slow source | `TSQ-SSR-02`: independent suspense queries run serially in one component | Sibling components or `useSuspenseQueries`, as `tanstack-query` says. |
| `REACT-BUNDLE-01`: boundary over async data | `TSQ-SSR-03`: Error Boundary over queries | The retry boundary is wired as `tanstack-query` says; `REACT-ASYNC-08` still requires it. |

---

## 5. Antipatterns

| Antipattern | ID |
| --- | --- |
| `await Promise.all` of every fetch before the first `return` of a page | `REACT-BUNDLE-01` |
| One `<Suspense>` around the whole page | `REACT-BUNDLE-02` |
| Secondary data awaited next to critical data | `REACT-BUNDLE-03` |
| Editor or chart statically imported by a page that rarely shows it | `REACT-BUNDLE-04` |
| Export or upload library at the top of a file used by one button | `REACT-BUNDLE-05` |
| Analytics SDK initialised before `render` | `REACT-BUNDLE-06` |
| `import(\`./x/${name}\`)` | `REACT-BUNDLE-07` |
| Preloading every link of a long list | `REACT-BUNDLE-08` |
| Package entry imported when a documented subpath exists | `REACT-BUNDLE-09` |
