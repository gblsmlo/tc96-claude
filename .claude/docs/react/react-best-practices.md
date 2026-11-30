---
title: React - Best Practices
link: https://react.dev/learn
tags:
  - react
  - performance
  - best-practices
  - agent-context
source: "Official React documentation (react.dev: cache, useMemo, useTransition, useEffectEvent, useSyncExternalStore); the tc96 React notes. External performance guides are background only and are not an authority here."
verified-at: 2026-11-30
---

# React — Best Practices

## Contents

- [1. How to use this note](#1-how-to-use-this-note)
- [2. Important practices](#2-important-practices)
- [3. Composition](#3-composition)
- [4. React `cache`](#4-react-cache)
- [5. Waterfalls](#5-waterfalls)
- [6. Server](#6-server)
- [7. Client data](#7-client-data)
- [8. Re-render](#8-re-render)
- [9. Rendering](#9-rendering)
- [10. JavaScript (gated)](#10-javascript-gated)
- [11. Advanced](#11-advanced)
- [12. Conflicts with the stack](#12-conflicts-with-the-stack)
- [13. Open gaps](#13-open-gaps)

> Top-level React practices, written without a framework. Each rule ends with a **Bridge** to the tc96 stack skill that implements it.
>
> **One rule, one home.** A rule that already has an ID elsewhere is cited, never restated. Only rules with no home get a `REACT-BP-*` ID, declared here and nowhere else.

Entry: [React.js](react-js.md) · Order of attack: [React - Performance and Concurrency](react-performance-and-concurrency.md) § 1 · Measurement: [React - Performance Measurement](react-performance-measurement.md)

---

## 1. How to use this note

- **Gate for every rule here:** a rule flagged "hot path or evidence only" (§ 10, and where marked) is not a finding on cold code. A review never flags a `.sort()` because it exists.
- **Memoization stands as written:** `REACT-PERF-01` and `REACT-PERF-02` come first. Check the React Compiler before applying anything in § 2 that it already does.
- **Measurement before optimizing** is not in this note; see the measurement note linked above.
- **Severity is fixed by this note:** the Severity column of each table is the severity of the rule, and a review never reclassifies it.

---

## 2. Important practices

Five practices that are cheap, safe and apply almost everywhere.

### 2.1 Derive during render

`REACT-PAT-01` is the rule (a derivable value never becomes its own state). It is repeated here only as the first practice because it is the most common mistake.

```tsx
// Wrong — a render, then an Effect, then a second render
const [fullName, setFullName] = useState('')
useEffect(() => { setFullName(`${first} ${last}`) }, [first, last])

// Correct
const fullName = `${first} ${last}`
```

> **Bridge:** `tanstack-query` — `select` derives from server data without a copy in state.

### 2.2 Subscribe to derived booleans

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-01` | A component **MUST** subscribe to the derived boolean it needs, **NEVER** to the continuous value it is computed from. | medium |

```tsx
// Wrong — re-renders on every pixel of resize
const width = useWindowWidth()
const isMobile = width < 768

// Correct — re-renders only when the answer flips
const isMobile = useMediaQuery('(max-width: 767px)')

// Wrong — every item re-renders when `active` changes
const active = useTabsStore((s) => s.active)
// Correct — only the two items whose answer changed re-render
const isActive = useTabsStore((s) => s.active === id)
```

> **Bridge:** `tanstack-query` and `tanstack-router` — `select` on `useQuery` and `useSearch`/`useRouterState` is the same principle.

### 2.3 Hoist static JSX

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-02` | JSX that depends on no prop or state **SHOULD** be hoisted to module level. Check `REACT-PERF-02` first: the React Compiler already does this. | medium |

```tsx
// Wrong — a new element on every render
function List({ items }: Props) {
  return <ul>{items.length ? items.map(row) : <p>No items</p>}</ul>
}

// Correct
const EMPTY = <p>No items</p>
function List({ items }: Props) {
  return <ul>{items.length ? items.map(row) : EMPTY}</ul>
}
```

Hoist only an element with no state, no per-render value and no key concern. Under an active Compiler it is noise, not a finding.

> **Bridge:** `bun-runtime` — the toolchain; no stack skill changes the rule. Applied in any component the UI kit owns.

### 2.4 Hoist non-primitive defaults

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-03` | A default value that is an array, object or function **MUST** be a module-level constant, **NEVER** a literal in the parameter list. | medium |

```tsx
// Wrong — a new [] each render breaks any memo, Effect dependency or selector downstream
function Rows({ items = [] }: { items?: Item[] }) { /* ... */ }

// Correct
const NO_ITEMS: Item[] = []
function Rows({ items = NO_ITEMS }: { items?: Item[] }) { /* ... */ }
```

The same applies to `?? []` in render and to a selector that returns `[]` for a missing value.

> **Bridge:** `tanstack-query` — `data ?? NO_ITEMS` keeps a stable identity for the consumer.

### 2.5 Condition on the element, not via props

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-04` | The parent **MUST** decide what renders and pass the element, **NEVER** a boolean that makes the child decide. Complements `REACT-PAT-04`. | medium |

```tsx
// Wrong — Card carries a flag for a footer only owners see
<Card showFooter={isOwner} />

// Correct — the parent owns the condition; the element is hoisted
const editFooter = <EditFooter />
<Card footer={isOwner ? editFooter : null} />
```

`REACT-PAT-04` says to solve content variation by composition before a new boolean prop; this rule says where the condition lives once you do.

> **Bridge:** `tanstack-router` — a route component decides from loader or context data and passes the element down.

---

## 3. Composition

Composition over props: `REACT-PAT-04`. A component with `title`, `icon`, `confirmText` and `hideCancel` props is a component with four rules in its signature.

```tsx
// Wrong
<Dialog title="Delete" icon={<Trash />} confirmText="Delete" hideCancel />

// Correct — slots
<Dialog>
  <Dialog.Header><Trash /> Delete</Dialog.Header>
  <Dialog.Footer><Dialog.Action>Delete</Dialog.Action></Dialog.Footer>
</Dialog>
```

### 3.1 Compound components with shared state

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-05` | Parts of a compound component **MUST** share state per instance — through Context, or through one store created per instance. A module-level store shared by every instance is **NEVER** used for it. | medium |

The agent reads `package.json` first.

- **No Zustand:** Context. The value is stabilized (`REACT-STATE-07`) and read with `use(Context)`. Context is not for frequently written state (`REACT-STATE-08`): a tabs selection is fine; a drag position is not.
- **Zustand present:** one store per instance, created with `createStore` inside `useState(() => ...)`, provided through Context, read by each part with `useStore(store, selector)`.

```tsx
// Context
const TabsContext = createContext<{ active: string; select: (id: string) => void } | null>(null)

function Tabs({ children, initial }: { children: ReactNode; initial: string }) {
  const [active, select] = useState(initial)
  const value = useMemo(() => ({ active, select }), [active])
  return <TabsContext value={value}>{children}</TabsContext>
}

function Tab({ id, children }: { id: string; children: ReactNode }) {
  const ctx = use(TabsContext)
  if (!ctx) throw new Error('Tab must be inside Tabs')
  return <button aria-selected={ctx.active === id} onClick={() => ctx.select(id)}>{children}</button>
}
```

```tsx
// Zustand — one store per instance
const TabsStoreContext = createContext<StoreApi<TabsState> | null>(null)

function Tabs({ children, initial }: { children: ReactNode; initial: string }) {
  const [store] = useState(() =>
    createStore<TabsState>((set) => ({ active: initial, select: (id) => set({ active: id }) })),
  )
  return <TabsStoreContext value={store}>{children}</TabsStoreContext>
}

function Tab({ id, children }: { id: string; children: ReactNode }) {
  const store = use(TabsStoreContext)
  if (!store) throw new Error('Tab must be inside Tabs')
  const isActive = useStore(store, (s) => s.active === id)
  const select = useStore(store, (s) => s.select)
  return <button aria-selected={isActive} onClick={() => select(id)}>{children}</button>
}
```

**Why one store per instance:** two `<Tabs>` on a page must not share a selection, and a store created in `useState` lives and dies with its instance. **Why selectors:** with Context every consumer re-renders when `active` changes; with `useStore(store, s => s.active === id)` only the two tabs whose answer changed re-render (`REACT-BP-01`).

A store holds interface state only. It **NEVER** holds remote data (`REACT-PAT-03`).

> **Bridge:** `tanstack-query` — data a part needs comes from a query hook inside the part, not from the compound's store.

### 3.2 Lift state into a dedicated provider

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-34` | State read or written by components that are not nested in one another **MUST** move into a dedicated provider placed at their closest common ancestor (`REACT-PAT-02`). The consumers need only be inside the provider's boundary, never visually nested in the component that renders the state. The state is **NEVER** reached by prop drilling, by a ref to the sibling, or by moving a component inside another only to reach its state. | high |

The provider owns the state and its actions; the components render and call actions. Where each one sits on screen is a layout decision, not a state decision.

```tsx
// Wrong — the draft lives inside Composer, so the Send button in the
// dialog footer cannot reach it without drilling a callback up and down
function ComposerDialog() {
  return (
    <Dialog>
      <Composer />                    {/* owns useState(draft) */}
      <Dialog.Footer>
        <SendButton />                {/* cannot read the draft */}
      </Dialog.Footer>
    </Dialog>
  )
}

// Correct — the provider owns the draft; both read it inside its boundary
function ComposerDialog() {
  return (
    <ComposerProvider>
      <Dialog>
        <Composer.Input />
        <Dialog.Footer>
          <Composer.Send />           {/* not inside Composer, still inside the provider */}
        </Dialog.Footer>
      </Dialog>
    </ComposerProvider>
  )
}

const ComposerContext = createContext<{
  draft: string
  setDraft: (value: string) => void
  send: () => void
} | null>(null)

function ComposerProvider({ children }: { children: ReactNode }) {
  const [draft, setDraft] = useState('')
  const send = useCallback(() => { /* submit draft */ setDraft('') }, [draft])
  const value = useMemo(() => ({ draft, setDraft, send }), [draft, send])
  return <ComposerContext value={value}>{children}</ComposerContext>
}
```

- **Where the provider goes:** at the closest common ancestor of the consumers, not higher (`REACT-PAT-02`). A provider at the app root for state two siblings use is the same mistake as a global.
- **The page is often that ancestor.** When the consumers are spread across one page (header, sidebar, content), the page wraps its content in the provider. The provider file still belongs to the feature, because state and actions are the journey; the page only composes it (`REACT-ARCH-09`). Where the file lives is decided by the structure skill (`frontend-arch`, today `react-structure`), not here.

```tsx
// features/invoices/index.ts exports InvoiceSelectionProvider, InvoiceList, BulkActionsBar
// routes/invoices.tsx — the page composes; it owns no state
function InvoicesPage() {
  return (
    <InvoiceSelectionProvider>
      <PageHeader actions={<BulkActionsBar />} />   {/* in the header */}
      <InvoiceList />                                {/* in the content */}
    </InvoiceSelectionProvider>
  )
}
```
- **Context or store:** the same choice as § 3.1. Frequent writes go to one store per instance (`REACT-STATE-08`); with Zustand, the provider creates the store in `useState(() => createStore(...))` and consumers read with selectors.
- **Remote data stays out** of the provider (`REACT-PAT-03`).

> **Bridge:** `tanstack-query` — a consumer that needs server data reads its query hook directly; the provider never copies it. `tanstack-router` — state that must survive a refresh or be shared by link goes to search params (`REACT-PAT-10`), not to a provider.

Longer examples: the skill's `references/composition.md`.

---

## 4. React `cache`

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-06` | `cache` is for Server Components only: in a client-only app it is **NEVER** applied, and the answer is `useMemo` under `REACT-PERF-01` or, for remote data, `tanstack-query`. In a Server Component, `cache` **MUST NOT** be applied without all three: (1) the same function is called with the same arguments more than once in one render or request; (2) the measured cost of the operation justifies the memory and the argument comparison; (3) the React Compiler does not cover it. `cache` exists only in Server Components; in a client-only app the answer is `useMemo` under `REACT-PERF-01`, or `tanstack-query` for remote data. | medium |

Evidence (3): the Compiler memoizes components and Hooks. It does not deduplicate repeated calls of a plain function across the tree. Without (1) and (2), `REACT-PERF-01` already forbids it.

**Remote data from the client never uses `cache`.** It belongs to `tanstack-query` (§ 12).

**Verified — where it works.** The `cache` reference on react.dev (checked 2026-11-30) states three times that it is for Server Components only: "`cache` is only for use with React Server Components", "`cache` is for use in Server Components only", and "At this time, `cache` should only be used in Server Components and the cache will be invalidated across server requests". For a Client Component it points to `useMemo`.

Consequence: in a client-only app, `cache` is **not available as a practice**; the stack's answer is `useMemo` under `REACT-PERF-01` or, for remote data, TanStack Query. This note does not teach the Server Component usage, which is outside the stack. The page does not say whether `cache` is stable or canary; see § 13.

> **Bridge:** `tanstack-query` — dedupes remote calls by key; `elysia-build` — a server-side memo of a pure function is plain module-level code under § 6.

---

## 5. Waterfalls

A waterfall is work that waits for work it does not depend on.

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-07` | Independent async work **MUST** start together (`Promise.all`); a chain is allowed only on a real data dependency. | blocking |
| `REACT-BP-08` | Work whose result is needed later **MUST** start early and be awaited late. | blocking |
| `REACT-BP-09` | An `await` **MUST** sit inside the branch that uses its result; a cheap synchronous check **MUST** run before the `await`. | blocking |

```ts
// Wrong — the second call waits for the first for no reason
const user = await getUser(id)
const plan = await getPlan(id)

// Correct
const [user, plan] = await Promise.all([getUser(id), getPlan(id)])

// Start early, await late
const planPromise = getPlan(id)
const user = await getUser(id)
if (!user.active) return null
const plan = await planPromise

// Await in the branch, cheap check first
if (!flags.enabled) return null
const data = flags.needsData ? await load() : null
```

Also cited, not restated: fetch in an Effect is the waterfall's usual source (`REACT-EFFECT-06`); a promise created while rendering restarts on every render (`REACT-ASYNC-06`); Suspense boundaries per region so one slow piece does not hold the page (`REACT-ASYNC-01`); every boundary at a data boundary has an Error Boundary (`REACT-ASYNC-08`).

> **Bridge:** `tanstack-router` — load independent data in the route loader together; `tanstack-query` — `useSuspenseQueries` fetches several queries in parallel, where sequential `useSuspenseQuery` calls form a waterfall; `elysia-build` — handlers start independent calls together.

---

## 6. Server

Server code in this stack is the Elysia API.

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-10` | Request data **NEVER** lives in module-level mutable state. A per-request value is created per request (`TSQ-SSR-04` for the `QueryClient`). | high |
| `REACT-BP-11` | Static I/O (a file, a template, a compiled schema) **MUST** be read once at module level, **NEVER** per request. | high |
| `REACT-BP-12` | A cross-request cache **MUST** be bounded in size and age, and its key **MUST NOT** let one user's data answer for another. | high |
| `REACT-BP-13` | Calls to an external service, one per item, **MUST** run in parallel with a bounded concurrency. This does not apply to the database: see § 12. | high |

```ts
// Wrong — a second request overwrites the first's user
let currentUser: User
app.get('/me', async ({ headers }) => { currentUser = await auth(headers); return render() })

// Correct
app.get('/me', async ({ headers }) => render(await auth(headers)))
```

> **Bridge:** `elysia-build` (state per request, `derive`/context, module-level setup); `drizzle-query` for per-item database reads, which are one query, not a loop.

---

## 7. Client data

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-14` | A request for the same data **MUST** be deduplicated by key. Remote data is never cached by hand (§ 12). | medium |
| `REACT-BP-15` | A global event (`resize`, `scroll`, `keydown`) read by many components **MUST** use one shared listener, not one per component. Store it with `useSyncExternalStore` (`REACT-UTIL-03`, `REACT-UTIL-04`). | medium |
| `REACT-BP-16` | A `scroll`, `touchstart` or `touchmove` listener that never calls `preventDefault` **MUST** be `{ passive: true }`. | medium |
| `REACT-BP-17` | Persisted storage **MUST** be versioned and minimal: a version key, only what must survive a reload, and a parse that tolerates old or corrupt values. | medium |
| `REACT-BP-18` | A repeated read of `localStorage` or `sessionStorage` **SHOULD** be read once and held in memory. Hot path or evidence only. | medium |

```ts
// Wrong — one listener per component
useEffect(() => { window.addEventListener('scroll', onScroll) ; return () => window.removeEventListener('scroll', onScroll) }, [])

// Correct
useEffect(() => {
  window.addEventListener('scroll', onScroll, { passive: true })
  return () => window.removeEventListener('scroll', onScroll)
}, [])
```

The snippet fixes `REACT-BP-16`; for `REACT-BP-15` move the subscription into a single store and read it with a selector (`REACT-BP-01`).

> **Bridge:** `tanstack-query` — dedupe by `queryKey`; `tanstack-router` — search params are the persisted state of a screen, before storage.

---

## 8. Re-render

Order of attack: [React - Performance and Concurrency](react-performance-and-concurrency.md) § 1. This section adds rules the order does not list.

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-19` | A component **MUST NOT** be defined inside another component. | medium |
| `REACT-BP-20` | State that only a callback needs **SHOULD** be read at the point of use (inside the handler), not subscribed to in render. | medium |
| `REACT-BP-21` | A computation with independent dependencies **SHOULD** be split so one changing input does not recompute the rest. Hot path or evidence only (`REACT-PERF-01`). | medium |

```tsx
// Wrong — Row is a new type on every render: it unmounts and remounts, losing state
function Table({ rows }: Props) {
  const Row = ({ r }: { r: RowData }) => <tr><td>{r.name}</td></tr>
  return <table>{rows.map((r) => <Row key={r.id} r={r} />)}</table>
}

// Correct
function Row({ r }: { r: RowData }) { return <tr><td>{r.name}</td></tr> }
function Table({ rows }: Props) { return <table>{rows.map((r) => <Row key={r.id} r={r} />)}</table> }
```

Read at the point of use: `const save = () => onSave(store.getState().draft)` instead of subscribing to `draft` in a component that only saves.

A transient, high-frequency value that must not render (pointer position, scroll offset) goes in a ref: `REACT-REF-02` says a value that updates the UI is state, so the converse is this case; never read it in render (`REACT-REF-01`).

Cited: state placement `REACT-PAT-02`; updater form `REACT-STATE-01`; lazy initializer `REACT-STATE-04`; stable provider value `REACT-STATE-07`; no frequently written Context `REACT-STATE-08`; unmeasured memoization `REACT-PERF-01`/`-02`; `memo` needs stable props `REACT-PERF-03`.

> **Bridge:** `tanstack-query` — `select` limits the re-render to the slice a component reads.

---

## 9. Rendering

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-22` | A conditional **MUST** be explicit. `count && <X />` with a number renders `0`; use `count > 0 ? <X /> : null`. | medium |
| `REACT-BP-23` | A long, mostly off-screen section **SHOULD** use CSS `content-visibility: auto`. Complements `REACT-PERF-09`. Evidence only. | medium |
| `REACT-BP-24` | An animation **MUST** target a wrapper element, **NEVER** the `<svg>` itself. | medium |
| `REACT-BP-25` | SVG path data **SHOULD** have its decimal precision reduced when it is inlined in volume. Evidence only. | medium |

```tsx
// Wrong — renders "0" when there are no messages
{messages.length && <Badge count={messages.length} />}
// Correct
{messages.length > 0 ? <Badge count={messages.length} /> : null}
```

`content-visibility: auto` needs `contain-intrinsic-size` or the scrollbar jumps. It reduces paint and layout, not the number of React nodes: a large list still needs `REACT-PERF-09`.

Use `useTransition` over a hand-written loading flag; cited, not restated: `REACT-ASYNC-10` (transition for an update that may suspend), `REACT-ASYNC-02` (fallback with the real size), `REACT-DOM-07` (preload few resources).

> **Bridge:** `tanstack-router` — `pendingComponent` and preloading are the route-level form of the same ideas; `tanstack-query` — `placeholderData`/`keepPreviousData` keep content visible during a refetch.

---

## 10. JavaScript (gated)

**Gate: hot path or evidence only.** A rule here is a finding only when the code runs in a loop over a large collection, on every render of a frequently rendered component, or on a measured slow path (`REACT-PERF-01`). On cold code it is a suggestion at most, never a finding.

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-BP-26` | A repeated lookup by key in a hot path **SHOULD** use a `Map` built once, not `find` inside a loop. | low |
| `REACT-BP-27` | A repeated membership test in a hot path **SHOULD** use a `Set`, not `includes` on an array. | low |
| `REACT-BP-28` | Chained `filter`/`map` over a large array **SHOULD** be combined into one pass (`flatMap` or a loop). | low |
| `REACT-BP-29` | Finding a min or max over a large array **SHOULD** use one loop, not a sort. | low |
| `REACT-BP-30` | A `RegExp` built from a constant **SHOULD** be hoisted to module level. | low |
| `REACT-BP-31` | A cheap check (length, identity, flag) **SHOULD** exit early before the expensive comparison. | low |
| `REACT-BP-32` | DOM reads and writes in a loop **SHOULD** be batched: all reads, then all writes. | low |
| `REACT-BP-33` | Non-critical work **SHOULD** run in `requestIdleCallback` (with a timeout fallback where unsupported). | low |

```ts
// Hot path: 10k rows × 10k ids
const byId = new Map(users.map((u) => [u.id, u]))
const rows = orders.map((o) => ({ ...o, user: byId.get(o.userId) }))
```

Sorting: a sort that mutates props or state is wrong whatever the path (`REACT-PURE-03`); use `toSorted`. That is correctness, not this gate.

> **Bridge:** `drizzle-query` — sort, filter and join in the database before reaching for a `Map` in JavaScript; `bun-runtime` — the runtime these snippets run on.

---

## 11. Advanced

No new IDs; both rules have a home.

- **Initialize the app once at module level, not in an Effect.** An Effect-based init runs twice under `<StrictMode>`; removing StrictMode to hide it is wrong (`REACT-DOM-06`).
- **Prefer `useEffectEvent` over the latest-ref pattern for logic an Effect fires.** A callback called from an event handler or an async action keeps the latest-ref pattern, updated outside render (`REACT-HK-02`). Writing a ref during render violates `REACT-REF-01`; an Effect Event never goes into the dependency array (`REACT-EFFECT-08`); dependencies stay complete (`REACT-EFFECT-02`).

> **Bridge:** `bun-runtime` — the module-level initialization of a server entry; `tanstack-router` — router creation at module level.

---

## 12. Conflicts with the stack

The detailed table is the skill's `references/conflicts.md`. The decisions:

| Topic | Winner |
| --- | --- |
| remote data dedup | `tanstack-query`; never a manual cache for remote data |
| subscribe to a derived value | principle here (`REACT-BP-01`); the implementation is `select` in `tanstack-query` / `tanstack-router` |
| list plus per-item data | `drizzle-query`: one query in the database; `Promise.all` only for independent external calls |
| Zustand store | never holds remote data (`REACT-PAT-03`); `tanstack-query` wins |
| memoization | `REACT-PERF-01`/`-02` stand: evidence first, Compiler first |

---

## 13. Open gaps

- **`cache` stability.** The react.dev `cache` page marks it as Server Components only and does not state whether it is stable or canary. Not verified.
- **`cache` in server rendering without Server Components.** Not documented on the page; this note makes no claim.
- **Bundle splitting, lazy loading, preload and Suspense streaming** are owned by `react-bundle` (`REACT-BUNDLE-*`), not by this note.
- **`content-visibility` and SVG precision** (`REACT-BP-23`, `REACT-BP-25`) are browser-level practices; this note did not verify them against react.dev, which does not cover them. Treat them as evidence-only.
