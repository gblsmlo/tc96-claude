---
description: Which built-in Hook fits each need, with the rule that governs it.
---

# Decision table: which built-in Hook

A router, not a copy. Each row sends a need to the ID that governs it; the rule text is in the note that declares the ID (see `id-map.md`). Same rows as [React - Hook Authoring](../../../docs/react/react-hook-authoring.md) § 2, with the wrong reflex.

| The need | Use | Not | Rules |
| --- | --- | --- | --- |
| a value derivable from props or state | a plain expression in render | `useState` + `useEffect` | `REACT-PAT-01` |
| local state | `useState` | a ref | `REACT-STATE-01`, `REACT-STATE-04`, `REACT-REF-02` |
| several related transitions | `useReducer` with a pure reducer | many `useState` | `REACT-STATE-05` |
| mutually exclusive states | a discriminated union | parallel booleans | `REACT-STATE-06` |
| a value that must not cause a render | `useRef`, read and written in handlers and Effects | a ref read in render | `REACT-REF-01`, `REACT-REF-02` |
| logic that answers a click or submit | the event handler | an Effect watching state | `REACT-EFFECT-05` |
| synchronize with something outside React | `useEffect` with cleanup and complete dependencies | an Effect that only sets state | `REACT-EFFECT-01`, `REACT-EFFECT-02`, `REACT-EFFECT-03` |
| an Effect that reads a fresh value without resubscribing | `useEffectEvent`, called only by the Effect | an Effect Event in the dependency array, as a prop, or called from a handler | `REACT-EFFECT-07`, `REACT-EFFECT-08`, `REACT-EFFECT-09`, `REACT-HK-02` |
| a callback called from a handler or async action that needs the latest prop | a ref written in an Effect | `useEffectEvent`, a ref written in render | `REACT-HK-02`, `REACT-REF-01` |
| state that resets when an id or session changes | `key` on the owner | an Effect calling the setter | `REACT-HK-03`, `REACT-PAT-01` |
| layout measured before paint | `useLayoutEffect`, justified | `useEffect` with a flicker | `REACT-EFFECT-10` |
| a browser API or a module store | `useSyncExternalStore` | `useState` + `useEffect` copy | `REACT-HK-05`, `REACT-UTIL-03`, `REACT-UTIL-04`, `REACT-UTIL-05` |
| an accessibility id | `useId` | a counter, a list key | `REACT-UTIL-01`, `REACT-UTIL-02` |
| state used by components not nested in one another | a dedicated provider exposing `{ state, actions, meta }` | prop drilling, a ref to a sibling | `REACT-BP-34`, `REACT-HK-01`, `REACT-PAT-02` |
| context for a frequently written value | an external store | Context | `REACT-STATE-08` |
| remote data | `tanstack-query` | `useState` + `useEffect` fetch | `REACT-PAT-03`, `REACT-EFFECT-06` |
| the URL is the state | `tanstack-router` | `useState` | `REACT-PAT-10` |
| actions returned by a Hook | stable identity, functional setState | functions rebuilt each render | `REACT-HK-04`, `REACT-STATE-01`, `REACT-PERF-02` |
| pure stateless logic | a regular function | a Hook | `REACT-HOOK-05` |
