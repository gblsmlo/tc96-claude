---
description: "Working examples for composition: slots, providers and compound state (REACT-BP-05, REACT-BP-34, REACT-PAT-04)."
---

# Composition

Rules: [React - Best Practices](../../../docs/react/react-best-practices.md) § 3 (`REACT-BP-05`, `REACT-BP-34`) and `REACT-PAT-04`. This file adds working examples; it declares no rule.

## Decision

```
Need a variation of content or layout?
  -> slots / children first (REACT-PAT-04), a boolean prop last.
Components in different places on screen need the same state?
  -> a dedicated provider at their closest common ancestor (REACT-BP-34);
     consumers only need to be inside its boundary, not inside each other
Parts that share state?
  -> read package.json
       no zustand  -> Context: stabilized value (REACT-STATE-07), use(Context)
       zustand     -> one store per instance: createStore in useState(() => ...),
                      provided by Context, parts use useStore(store, selector)
Is the state written often (drag, pointer)?
  -> not Context (REACT-STATE-08); a store with selectors, or a ref (REACT-REF-02)
Is any of it remote data?
  -> not here: tanstack-query (REACT-PAT-03)
```

## Dialog: slots instead of props

```tsx
// Wrong — each new need adds a prop
<Dialog title="Delete" icon={<Trash />} confirmText="Delete" hideCancel />

// Correct
<Dialog>
  <Dialog.Header><Trash /> Delete</Dialog.Header>
  <Dialog.Footer><Dialog.Action>Delete</Dialog.Action></Dialog.Footer>
</Dialog>
```

The caller can omit the cancel button by omitting it; no `hideCancel` exists to maintain.

## Tabs without Zustand (Context)

```tsx
type TabsContextValue = { active: string; select: (id: string) => void }
const TabsContext = createContext<TabsContextValue | null>(null)

function useTabs() {
  const ctx = use(TabsContext)
  if (!ctx) throw new Error('Tabs parts must be inside <Tabs>')
  return ctx
}

export function Tabs({ initial, children }: { initial: string; children: ReactNode }) {
  const [active, select] = useState(initial)
  const value = useMemo(() => ({ active, select }), [active])
  return <TabsContext value={value}>{children}</TabsContext>
}

export function Tab({ id, children }: { id: string; children: ReactNode }) {
  const { active, select } = useTabs()
  return <button role="tab" aria-selected={active === id} onClick={() => select(id)}>{children}</button>
}

export function TabPanel({ id, children }: { id: string; children: ReactNode }) {
  return useTabs().active === id ? <div role="tabpanel">{children}</div> : null
}
```

Every part re-renders when `active` changes: acceptable for a handful of tabs. The `useMemo` is the `REACT-STATE-07` exception to `REACT-PERF-01`, not speculative memoization.

## Tabs with Zustand (one store per instance)

```tsx
import { createStore, useStore, type StoreApi } from 'zustand'

type TabsState = { active: string; select: (id: string) => void }
const TabsStoreContext = createContext<StoreApi<TabsState> | null>(null)

function useTabsStore<T>(selector: (s: TabsState) => T): T {
  const store = use(TabsStoreContext)
  if (!store) throw new Error('Tabs parts must be inside <Tabs>')
  return useStore(store, selector)
}

export function Tabs({ initial, children }: { initial: string; children: ReactNode }) {
  const [store] = useState(() =>
    createStore<TabsState>((set) => ({ active: initial, select: (id) => set({ active: id }) })),
  )
  return <TabsStoreContext value={store}>{children}</TabsStoreContext>
}

export function Tab({ id, children }: { id: string; children: ReactNode }) {
  const isActive = useTabsStore((s) => s.active === id)
  const select = useTabsStore((s) => s.select)
  return <button role="tab" aria-selected={isActive} onClick={() => select(id)}>{children}</button>
}
```

- **Per instance:** `useState(() => createStore(...))` runs once per mounted `<Tabs>`. Two `<Tabs>` on a page keep separate selections, and the store is discarded with its instance. A store created at module level would be shared by both.
- **Selectors:** `s.active === id` returns a boolean (`REACT-BP-01`). When `active` changes, only the tab that became active and the one that stopped being active re-render; the other tabs' selector result is unchanged.
- The store holds interface state only, never remote data (`REACT-PAT-03`).
