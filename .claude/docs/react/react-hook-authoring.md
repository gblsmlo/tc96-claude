---
title: React - Hook Authoring
link: https://react.dev/learn/reusing-logic-with-custom-hooks
tags:
  - react
  - hooks
  - custom-hooks
  - agent-context
source: "Official React documentation (react.dev: Reusing Logic with Custom Hooks, useEffectEvent, You Might Not Need an Effect, useSyncExternalStore, useRef); the tc96 React notes; a real case from tc96-parttens (Record Dialog, use-settled-action.ts)."
verified-at: 2026-11-30
---

# React — Hook Authoring

## Contents

- [1. How to use this note](#1-how-to-use-this-note)
- [2. Which built-in Hook](#2-which-built-in-hook)
- [3. Shape of a shared Hook](#3-shape-of-a-shared-hook)
- [4. Latest value for a callback](#4-latest-value-for-a-callback)
- [5. Reset state on identity change](#5-reset-state-on-identity-change)
- [6. Stable API](#6-stable-api)
- [7. External subscriptions](#7-external-subscriptions)
- [8. Conflicts with the stack](#8-conflicts-with-the-stack)
- [9. Open gaps](#9-open-gaps)

> Writing a custom Hook and choosing the right built-in one. Rules that already have an ID live in their own note and are cited, never restated. Only rules with no home get a `REACT-HK-*` ID, declared here and nowhere else.

Entry: [React.js](react-js.md) · Hooks: [React - Hooks](react-hooks.md) · Effects: [React - Effects and Synchronization](react-effects-and-synchronization.md)

---

## 1. How to use this note

- **Is it a Hook at all?** Pure, stateless logic is a function, not a Hook (`REACT-HOOK-05`). A Hook is named for the feature's intent (`REACT-HOOK-04`), returns something small (`REACT-HOOK-06`) and obeys the Rules of Hooks inside (`REACT-HOOK-07`).
- **Severity:** `high` is a bug waiting for a trigger, `medium` is a maintenance or churn cost. Neither is a finding without the passage read and a `file:line`.
- **Remote data** is never a custom Hook written here: `tanstack-query` owns it and wins (`REACT-PAT-03`).
- **Compiler first:** check whether the React Compiler is active before applying § 6 (`REACT-PERF-02`).

---

## 2. Which built-in Hook

The routing table is the skill's `references/decision-table.md`. It sends each need to the rule that already governs it; nothing is restated here.

| Need | Rules |
| --- | --- |
| value derivable from props or state | `REACT-PAT-01` |
| local state, next value from the previous | `REACT-STATE-01`, `REACT-STATE-04` |
| mutually exclusive states | `REACT-STATE-06` |
| synchronize with something outside React | `REACT-EFFECT-01`, `REACT-EFFECT-02` |
| respond to a click or submit | `REACT-EFFECT-05` |
| value that must not cause a render | `REACT-REF-01`, `REACT-REF-02` |
| subscribe to an external store | `REACT-UTIL-03`, `REACT-UTIL-04`, `REACT-HK-05` |
| logic fired by an Effect that reads fresh values | `REACT-EFFECT-07`..`REACT-EFFECT-09` |
| state shared by parts | `REACT-HK-01`, `REACT-BP-34` |

---

## 3. Shape of a shared Hook

### 3.1 One interface, many implementations

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-HK-01` | A Hook or provider shared by several parts **MUST** expose one interface `{ state, actions, meta }`, and the UI **MUST** depend only on that interface. The provider chooses the implementation (`useState`, a per-instance store, a server-synced state); a part **NEVER** imports the implementation. | medium |

The provider is the dependency-injection point: swapping `useState` for a server-synced state changes the provider, not the parts. The provider's placement is `REACT-BP-34`; this rule is about the contract it publishes.

```tsx
// Wrong — the part knows the implementation and the store's shape
function SendButton() {
  const draft = useComposerStore((s) => s.draft)
  const send = useComposerStore((s) => s.send)
  return <button onClick={() => send(draft)}>Send</button>
}

// Correct — the part reads the interface; the provider picks the implementation
type ComposerContextValue = {
  state: { draft: string }
  actions: { setDraft: (value: string) => void; send: () => void }
  meta: { inputRef: RefObject<HTMLTextAreaElement | null> }
}

function SendButton() {
  const { state, actions } = useComposer()
  return <button onClick={actions.send} disabled={!state.draft}>Send</button>
}

function ComposerProvider({ children }: { children: ReactNode }) {
  const [draft, setDraft] = useState('') // or a server-synced implementation
  const inputRef = useRef<HTMLTextAreaElement>(null)
  const value = useMemo(
    () => ({ state: { draft }, actions: { setDraft, send: () => {} }, meta: { inputRef } }),
    [draft],
  )
  return <ComposerContext value={value}>{children}</ComposerContext>
}
```

`state` is what renders, `actions` is what the user can do, `meta` is what is neither (refs, ids, flags). A frequently written `state` does not belong in Context (`REACT-STATE-08`).

> **Bridge:** `react-best-practices` — provider placement (`REACT-BP-34`) and compound state (`REACT-BP-05`); `tanstack-query` — server data a part needs comes from a query Hook inside the part, never from this interface.

---

## 4. Latest value for a callback

### 4.1 `useEffectEvent` only for Effect-fired logic

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-HK-02` | `useEffectEvent` **MUST** wrap only logic that an Effect fires (`REACT-EFFECT-09`). A callback called from an event handler or an async action **MUST** keep its latest value in a ref that is updated outside render, in an Effect (`REACT-REF-01`), and **NEVER** be an Effect Event, which cannot leave the Effect (`REACT-EFFECT-07`). | high |

An Effect Event is documented only for calls from inside an Effect; a call from a handler is outside its contract. The ref is not the "latest-ref pattern to avoid" when nothing in an Effect calls the callback: there is no Effect Event to prefer.

```tsx
// Wrong — the Effect Event is called by `run`, an async action, not by an Effect
function useSettledAction(onAccepted: () => void) {
  const accepted = useEffectEvent(onAccepted)
  return useCallback(async () => {
    await save()
    accepted() // an Effect Event called outside an Effect
  }, [])
}

// Correct — tc96-parttens use-settled-action.ts: the ref is written in an Effect,
// read from `run`
function useSettledAction(onAccepted: () => void) {
  const accepted = useRef(onAccepted)
  useEffect(() => {
    accepted.current = onAccepted
  })

  return useCallback(async () => {
    await save()
    accepted.current()
  }, [])
}
```

Writing `accepted.current = onAccepted` in the body of the Hook, during render, breaks `REACT-REF-01`.

> **Bridge:** `react-developer` — the self-check for refs and Effects; `react-best-practices` § 11 prefers `useEffectEvent` over a latest-ref when an Effect is the caller, which is the case this rule does not cover.

---

## 5. Reset state on identity change

### 5.1 `key` or adjustment during render

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-HK-03` | State that must reset when an identity prop changes (an id, an `open` session) **MUST** reset through a `key` on the component that owns the state, or through an adjustment during render, **NEVER** through an Effect that calls its setter on that prop. The `key` is the identity of the session: the id, or a counter bumped when the session opens. | medium |

`REACT-PAT-01` forbids deriving state in an Effect; this rule adds what to use instead and what the `key` is. An Effect that also does a side effect on the change (a generation counter that invalidates in-flight work, a cleanup) is synchronization, not a reset, and stays an Effect (`REACT-EFFECT-01`).

```tsx
// Wrong — a render with stale state, then an Effect, then a second render
function SubmitButton({ open }: { open: boolean }) {
  const [pending, setPending] = useState(false)
  useEffect(() => {
    if (!open) setPending(false)
  }, [open])
  // ...
}

// Correct — a new `key` per dialog session mounts fresh state
<Dialog open={open}>
  <SubmitButton key={sessionId} />
</Dialog>
```

Adjustment during render, when a `key` is not available: store the previous prop in state and set state during render when it differs. A reset the Effect owns because of a side effect (legitimate):

```tsx
useEffect(() => {
  generation.current += 1 // invalidates in-flight work: a side effect, not only a reset
  setPending(false)
}, [open])
```

> **Bridge:** `react-developer` — the `key` row of the Effect decision table; `react-hook-form` — `reset()` for form values.

---

## 6. Stable API

### 6.1 Actions keep their identity

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-HK-04` | A Hook **MUST** return actions whose identity does not change between renders: no value captured from render in them, the next state through the updater form (`REACT-STATE-01`). Consumers and dependency arrays **NEVER** churn because of a Hook that rebuilds its functions. | medium |

Under an active React Compiler this is free: it memoizes the returned functions. Check it first (`REACT-PERF-02`); a hand-written `useCallback` there is noise.

```tsx
// Wrong — a new `increment` every render, and `count` in its closure
function useCounter() {
  const [count, setCount] = useState(0)
  const increment = () => setCount(count + 1)
  return { count, increment }
}

// Correct — stable action, no stale closure
function useCounter() {
  const [count, setCount] = useState(0)
  const increment = useCallback(() => setCount((c) => c + 1), [])
  return { count, increment }
}
```

> **Bridge:** `react-best-practices` — memoization stands under `REACT-PERF-01` and `REACT-PERF-02`.

---

## 7. External subscriptions

### 7.1 `useSyncExternalStore` with a module-level `subscribe`

| ID | Rule | Severity |
| --- | --- | --- |
| `REACT-HK-05` | A Hook that reads an external source (a browser API, a module store) **MUST** subscribe through `useSyncExternalStore`, **NEVER** through `useState` plus an Effect that writes the source into state. `subscribe` is declared at module level, or built from the Hook's arguments with their identity stable (`REACT-UTIL-04`), and `getSnapshot` returns a stable value (`REACT-UTIL-03`). | medium |

`REACT-UTIL-03` to `REACT-UTIL-05` cover the arguments; this rule is the choice of `useSyncExternalStore` over a copy in state, which tears under concurrent rendering.

```tsx
// Wrong — a copy of the source in state, a render behind it
function useOnlineStatus() {
  const [online, setOnline] = useState(navigator.onLine)
  useEffect(() => {
    const on = () => setOnline(true)
    const off = () => setOnline(false)
    window.addEventListener('online', on)
    window.addEventListener('offline', off)
    return () => {
      window.removeEventListener('online', on)
      window.removeEventListener('offline', off)
    }
  }, [])
  return online
}

// Correct — module-level subscribe, stable identity
function subscribe(callback: () => void) {
  window.addEventListener('online', callback)
  window.addEventListener('offline', callback)
  return () => {
    window.removeEventListener('online', callback)
    window.removeEventListener('offline', callback)
  }
}

function useOnlineStatus() {
  return useSyncExternalStore(subscribe, () => navigator.onLine, () => true)
}
```

> **Bridge:** `react-best-practices` — listener rules (`REACT-BP-15`..`REACT-BP-18`); `tanstack-router` — search params and location before a hand-written subscription.

---

## 8. Conflicts with the stack

| Topic | Winner |
| --- | --- |
| a Hook that fetches or caches remote data | `tanstack-query`; never a custom Hook with `useState` plus an Effect (`REACT-PAT-03`, `REACT-EFFECT-06`) |
| a Hook that reads route, params or search | `tanstack-router` Hooks; never a copy in state (`REACT-PAT-10`) |
| render cost, memoization | `react-best-practices`: `REACT-PERF-01` and `REACT-PERF-02` stand |
| form state | `react-hook-form` |

---

## 9. Open gaps

- **Latest-ref versus `useEffectEvent`.** [React - Best Practices](react-best-practices.md) § 11 says "prefer `useEffectEvent` over the latest-ref pattern" without the caller condition; `REACT-HK-02` is the condition. Not edited there.
- **`REACT-HOOK-06` has no number.** "Small and explicit" is judged by feel; the probe uses more than six fields as a pointer only.
